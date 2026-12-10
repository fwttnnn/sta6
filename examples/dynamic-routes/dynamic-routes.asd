(asdf:defsystem "dynamic-routes"
  :depends-on ("sta6")
  :serial t
  :components ((:file "data/posts")
               (:file "pages/blog/+year+/+slug+/page")
               (:file "pages/blog/+year+/page")
               (:file "pages/page")
               ;; NOTE: make sure the entry point
               ;;       is the last one that's loaded.
               (:file "dynamic-routes")))
