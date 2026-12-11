(defpackage #:pages/docs/+slug+
  (:use #:cl)
  (:export #:routes
           #:render))

(defun pages/docs/+slug+:routes ()
  (let ((root (truename "docs/")))
    (mapcar
      (lambda (path)
        (namestring
          (make-pathname
            :type nil
            :defaults (uiop:enough-pathname path root))))
      (sta6:walk root))))

(defun pages/docs/+slug+:render (slug)
  (layouts/default:html5
    (let ((path (merge-pathnames (format nil "~a.md" slug)
                                 (uiop:ensure-directory-pathname (truename "docs/")))))
      (multiple-value-bind (metadata content)
          (utils/markdown:split path)
        (flet ((inline-html (str)
                 (let* ((html (with-output-to-string (out) (3bmd:parse-string-and-print-to-stream str out)))
                        (start (search "<p>" html))
                        (end   (search "</p>" html :from-end t)))
                   (concatenate 'string (subseq html (+ start 3) end)))))
         (:h1 (:raw (inline-html (or (getf metadata :title) "")))
           (loop for tag in (getf metadata :tags)
                 collect (:small
                           (:a :style "text-decoration: none; color: inherit; margin-left: 6px;"
                               :href "/important"
                             (:small :style "font-size: 0.4em; background: #ADADFF;"
                                (string-upcase tag))))))
         (:raw
           (with-output-to-string (out)
             (3bmd:parse-string-and-print-to-stream content out))))))))
