(asdf:defsystem "blog"
  :depends-on ("sta6" "3bmd" "3bmd-ext-code-blocks")
  :serial nil
  :components ((:file "components/links")
               (:file "pages/posts/+slug+")
               (:file "pages/posts/page")
               (:file "pages/page")
               ;; NOTE: make sure the entry point
               ;;       is the last one that's loaded.
               (:file "blog")))
