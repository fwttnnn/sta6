(defpackage #:pages/404
  (:use #:cl)
  (:export #:render))

(defun pages/404:render ()
  (layouts/main:html5
    (:p "lost? go " (:a :href "/" "back") ".")))
