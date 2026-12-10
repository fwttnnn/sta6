(defpackage #:pages/posts/page
  (:use #:cl)
  (:export #:render))

(defun pages/posts/page:render ()
  (sta6:html5
    (:h1 "Posts")
    (:p "Browse all my posts:")
    (components/links:render)))
