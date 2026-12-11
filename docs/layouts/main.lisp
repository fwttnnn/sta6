(defpackage #:layouts/main
  (:use #:cl)
  (:export #:html5))

(defmacro layouts/main:html5 (&body body)
  `(layouts/default:html5
     (:h1
       "sta6: "
       (:small "sta(six), static "
         (:a :style "text-decoration: none; color: inherit;"
             :href "/important"
           (:small :style "font-size: 0.4em; background: #ADADFF;"
              "BETA"))))
     ,@body
     (:footer
       (:small "generated with " (:code "sta6") "."))))
