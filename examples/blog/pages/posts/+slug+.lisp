(defpackage #:pages/posts/+slug+
  (:use #:cl)
  (:export #:routes
           #:render))

(defun pages/posts/+slug+:routes ()
  (let ((root (truename "posts/")))
    (mapcar
      (lambda (path)
        (namestring
          (make-pathname
            :type nil
            :defaults (uiop:enough-pathname path root))))
      (sta6:walk root))))

(defun pages/posts/+slug+:render (slug)
  (sta6:html5
    (let* ((path (merge-pathnames (format nil "~a.md" slug)
                                  (uiop:ensure-directory-pathname (truename "posts/"))))
           (file (uiop:read-file-string path)))
      (:raw
        (with-output-to-string (out)
          (3bmd:parse-string-and-print-to-stream file out))))))
