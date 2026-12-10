(defpackage #:pages/page
  (:use #:cl)
  (:export #:render))

(defun pages/page:render ()
  (sta6:html5
    (:h1 "Blog")
    (:p "Welcome to my blog!")
    (:ul
      (:li (:a :href "/posts" "posts/")))))
