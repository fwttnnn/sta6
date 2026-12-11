(defpackage #:utils/markdown
  (:use #:cl)
  (:export #:split #:metadata #:content))


(defun trim--windows-crlf (str)
  (string-right-trim '(#\Return #\Space #\Tab) str))

(defun utils/markdown:split (fp)
  (with-input-from-string (stream (uiop:read-file-string fp))
    (let ((first-line (trim--windows-crlf (read-line stream nil))))
      (when (not (equal first-line "---"))
        (return-from utils/markdown:split
              (values nil (uiop:read-file-string fp))))
      (let* ((metadata (uiop:safe-read-from-string
                        (with-output-to-string (out)
                          (loop for line = (trim--windows-crlf (read-line stream nil))
                               while line
                               until (equal line "---")
                               do (write-line line out)))))
             (body (uiop:slurp-stream-string stream)))
        (values
          metadata
          body)))))

(defun utils/markdown:metadata (fp)
  (multiple-value-bind (metadata content)
      (utils/markdown:split fp)
    (declare (ignore content))
    metadata))

(defun utils/markdown:content (fp)
  (multiple-value-bind (metadata content)
      (utils/markdown:split fp)
    (declare (ignore metadata))
    content))
  
