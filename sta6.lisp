(defpackage #:sta6
  (:use #:cl)
  (:export #:spit
           #:build
           #:watch
           #:html
           #:html5))

(defun sta6:spit (path fn &rest args)
  (ensure-directories-exist path)
  (with-open-file (out path :direction :output
                            :if-exists :supersede
                            :if-does-not-exist :create)
    (let ((*standard-output* out))
      (apply fn args))))
  
(defun sta6:build (&optional root)
  (let ((root (uiop:ensure-directory-pathname
                (truename (format nil "~a/pages/" (or root "."))))))
    (flet ((extract-package-name (filepath)
             (let* ((file-dirs (rest (pathname-directory filepath)))
                    (base-dirs (rest (pathname-directory root)))
                    (dirs      (nthcdr (length base-dirs) file-dirs)))
               (format nil "~{~a/~}~a"
                           dirs
                           (pathname-name filepath))))
           (replace-dynamic-route (slugs args)
             (let ((args (copy-list args)))
               (mapcan (lambda (slug)
                         (if (and (>= (length slug) 3)
                                  (char= (char slug 0) #\+)
                                  (char= (char slug (1- (length slug))) #\+))
                             ;; NOTE: you could pass ../ which would
                             ;;       write something beyond the src/ scope.
                             (remove-if (lambda (slug)
                                          (string= slug ".."))
                                        (uiop:split-string (princ-to-string (pop args))
                                                           :separator "/"))
                             (list slug)))
                       slugs))))
      (labels ((recurse (dir args)
                 (let ((saved-routes nil))
                   ;; NOTE: so that `setf saved-routes` would be called first,
                   ;;       refactor this later.
                   (dolist (filepath (sort (copy-list (uiop:directory-files dir))
                                           (lambda (a b)
                                             (cond ((string= (pathname-name a) "page") t)
                                                   ((string= (pathname-name b) "page") nil)
                                                   (t nil)))))
                     (let* ((pkg-name (extract-package-name filepath))
                            (pkg (find-package (string-upcase (concatenate 'string "pages/" pkg-name))))
                            (dirs (uiop:split-string pkg-name :separator "/"))
                            (filename (car (last dirs)))
                            (symbol-function-routes (find-symbol "ROUTES" pkg))
                            (symbol-function-render (find-symbol "RENDER" pkg)))
                       ;; TODO: check if parent is a dynamic slug
                       (if symbol-function-routes
                           (progn
                             (setf saved-routes (apply (symbol-function symbol-function-routes) args))
                             (dolist (route saved-routes)
                               (apply #'sta6:spit
                                      (make-pathname :directory `(:relative "build"
                                                                            ,@(replace-dynamic-route
                                                                                (if (string= filename "page")
                                                                                    (butlast dirs)
                                                                                    dirs)
                                                                                (append args (list route))))
                                                     :name "index"
                                                     :type "html")
                                      (symbol-function symbol-function-render)
                                      (append args (list route)))))
                           (if saved-routes
                             (dolist (route saved-routes)
                               (apply #'sta6:spit
                                      (make-pathname :directory `(:relative "build" ,@(replace-dynamic-route (butlast dirs) (append args (list route))) ,filename) :name "index" :type "html")
                                      (symbol-function symbol-function-render)
                                      (append args (list route))))
                             (apply #'sta6:spit
                                    (cond ((string= filename "404")  (make-pathname :directory '(:relative "build") :name "404" :type "html"))
                                          ((string= filename "page") (make-pathname :directory `(:relative "build" ,@(butlast dirs)) :name "index" :type "html"))
                                          (t                         (make-pathname :directory `(:relative "build" ,@(butlast dirs) ,filename) :name "index" :type "html")))
                                    (symbol-function symbol-function-render)
                                    args)))))
                   (dolist (sub-dir (uiop:subdirectories dir))
                     (if saved-routes
                         (dolist (route saved-routes)
                           (recurse sub-dir (append args (list route))))
                         (recurse sub-dir args))))))
        (recurse root '())))))

(defun time-it (label thunk)
  (let ((start (get-internal-real-time)))
    (unwind-protect
         (funcall thunk)
      (format t "[sta6 (~a) ::] ~,3f seconds~%"
              label
              (/ (- (get-internal-real-time) start)
                 (float internal-time-units-per-second))))))

(defun walk (dir)
  (append
    (uiop:directory-files dir)
    (mapcan #'walk
            (uiop:subdirectories dir))))

;; TODO: devs should (can just) not pass the system name,
;;       i'm still thinking on how best to find it automatially.
(defun sta6:watch (system &key root
                               (directories '()))
  (labels ((find-lisp-files (directory)
             (append (remove-if-not (lambda (file) (equal (pathname-type file) "lisp"))
                                    (uiop:directory-files directory))
                     (mapcan #'find-lisp-files (uiop:subdirectories directory))))
           (find-changed-files (previous current)
             (let ((changed '()))
               (maphash
                 (lambda (file write-date)
                   (unless (eql write-date (gethash file previous))
                     (push file changed)))
                 current)
               (nreverse changed)))
           ;; TODO(priority): slow.
           (file-snapshot (directories)
             (let ((snapshot (make-hash-table :test #'equal)))
               (dolist (directory directories)
                 (dolist (file (walk directory))
                   (let ((write-date (ignore-errors (file-write-date file))))
                     (when write-date
                       (setf (gethash (namestring file) snapshot)
                             write-date)))))
               snapshot))
           (reload-system-files-000 (system)
             (dolist (component (asdf:component-children (asdf:find-system system)))
               (when (typep component 'asdf:cl-source-file)
                 (load (asdf:component-pathname component)))))
           (recompile-system-files (system)
             (let ((asdf:*compile-file-warnings-behaviour* :warn)
                   (asdf:*compile-file-failure-behaviour* :warn))
               (asdf:compile-system system)))
           (reload-system-files (system)
             (let ((asdf:*compile-file-warnings-behaviour* :warn)
                   (asdf:*compile-file-failure-behaviour* :warn))
               (asdf:load-system system)))
           (system-directories (system)
             (flet ((system-files ()
                      (labels ((collect (component)
                                 (if (typep component 'asdf:module)
                                   (mapcan #'collect
                                           (asdf:component-children component))
                                   (if (typep component 'asdf:cl-source-file)
                                       (list (asdf:component-pathname component))
                                       nil))))
                        (collect (asdf:find-system system)))))
               (let ((directories (remove-duplicates
                                    (mapcar #'uiop:pathname-directory-pathname
                                            (system-files))
                                    :test #'equal)))
                 (flet ((parent-directories ()
                          (let ((root (asdf:system-source-directory (asdf:find-system system)))
                                (result '()))
                            (dolist (dir (sort (remove-if
                                                (lambda (dir)
                                                 (equal dir root))
                                                (copy-list directories))
                                              (lambda (a b)
                                                (< (length (namestring a))
                                                   (length (namestring b))))))
                              (unless (some (lambda (parent)
                                              (uiop:subpathp dir parent))
                                            result)
                                (push dir result)))
                            (nreverse result))))
                   (parent-directories))))))
    (let* ((directories (append directories (system-directories system)))
           (previous (file-snapshot directories)))
      (format t "[sta6 (~a) ::] watching~%" system)
      (loop
        (let ((current (file-snapshot directories)))
          (unless (equalp previous current)
            (format t "[sta6 (~a) ::] re-build~%" system)
            (handler-case
              (progn
                ;; (time-it "watch@compile"
                ;;   (lambda ()
                ;;     (recompile-system-files system)))
                ;; (time-it "watch@load/asdf"
                ;;   (lambda ()
                ;;     (reload-system-files system)))
                ;;(time-it "watch@load/asdf::manual"
                ;;  (lambda ()
                ;;    (reload-system-files-000 system))
                (time-it "watch@load"
                  (lambda ()
                    (dolist (file (find-changed-files previous current))
                      (when (equal (pathname-type file) "lisp")
                        (load file)))))
                (time-it "watch@build"
                  (lambda ()
                    ;; TODO: the fastest/dumbest re-build in existance.
                    (sta6:build root))))
              (error (e)
                (format t "~&[sta6 (~a) ::] ~a~%" system e)))
            (format t "[sta6 (~a) ::] done~%" system)
            (setf previous current)))))))

(defmacro sta6:html (&rest tags)
  `(spinneret:with-html
     ,@tags))

(defmacro sta6:html5 (&rest tags)
  (let ((head '())
        (body '()))
    (dolist (tag tags)
      (cond
        ((and (consp tag) (eq (first tag) :head)) (setf head (rest tag)))
        (t                                        (push tag body))))
    `(let ((spinneret:*suppress-inserted-spaces* t)
           (spinneret:*html-style* :tree)
           (*print-pretty* nil))
       (format t "<!DOCTYPE html>~%")
       (format t "~a~%" (spinneret:with-html-string
                          (:html
                            (:head ,@head)
                            (:body ,@(nreverse body))))))))
