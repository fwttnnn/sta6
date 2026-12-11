(defpackage #:sta6
  (:use #:cl)
  (:export #:spit
           #:walk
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
  
(defun sta6:walk (dir)
  (append
    (uiop:directory-files dir)
    (mapcan #'sta6:walk
            (uiop:subdirectories dir))))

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


;; TODO: devs should (can just) not pass the system name,
;;       i'm still thinking on how best to find it automatially.
(defun sta6:watch (system &optional root &key (interval 0.5))
  (labels ((find-lisp-files (directory)
             (append (remove-if-not (lambda (file) (equal (pathname-type file) "lisp"))
                                    (uiop:directory-files directory))
                     (mapcan #'find-lisp-files (uiop:subdirectories directory))))
           (file-snapshot (directories)
             (let ((snapshot (make-hash-table :test #'equal)))
               (dolist (directory directories)
                 (dolist (file (find-lisp-files directory))
                   (setf (gethash (namestring file) snapshot)
                         (file-write-date file))))
               snapshot))
           (reload-system-files (system)
             (dolist (component (asdf:component-children (asdf:find-system system)))
               (when (typep component 'asdf:cl-source-file)
                 (load (asdf:component-pathname component))))))
    (let* ((directories '("./"))
           (previous (file-snapshot directories)))
      (format t "[sta6 ::] watching~%")
      (loop
        (sleep interval)
        (let ((current (file-snapshot directories)))
          (unless (equalp previous current)
            (format t "[sta6 (~a) ::] re-build~%" system)
            (handler-case
              (progn
                (reload-system-files system)
                (sta6:build root))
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
       (format t "~a~%"
               (spinneret:with-html-string
                 (:html
                  (:head ,@head)
                  (:body ,@(nreverse body))))))))
