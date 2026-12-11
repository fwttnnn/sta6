(defpackage #:layouts/default
  (:use #:cl)
  (:export #:html5))

(defmacro layouts/default:html5 (&body body)
  `(sta6:html5
     (:head
       (:title "sta6 :: documentation")
       (:link :rel "stylesheet" :href "/styles/glob.css")
       (:meta :charset "UTF-8")
       (:meta :name "viewport" :content "width=device-width, initial-scale=1.0"))
     (:header
       (:nav
         (:ul :style "list-style: none; display: flex; gap: 12px; padding: 0;"
           (:li (:a :href "/"     "home/"))
           (:li (:a :href "/docs" "docs/")))))
     ,@body
     ;; for seamless routing, see: https://turbo.hotwired.dev/handbook/installing#in-compiled-form
     (:script :type "module"
              :src "https://cdn.jsdelivr.net/npm/@hotwired/turbo@latest/dist/turbo.es2017-esm.min.js")))
