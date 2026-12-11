(defpackage #:pages/page
  (:use #:cl)
  (:export #:render))

(defun pages/page:render ()
  (layouts/main:html5
    (:p "static site generator, for Common Lisp.")
    (:ul
      (:li (:a :href "/docs/overview" "what is sta6?"))
      (:li (:a :href "https://github.com/fwttnnn/sta6" :target "_blank" "github")))))
