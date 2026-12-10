(asdf:defsystem "docs"
  :depends-on ("sta6" "3bmd" "3bmd-ext-code-blocks")
  :serial t
  :components ((:file "components/links")
               (:file "layouts/main")
               (:file "pages/docs/+slug+")
               (:file "pages/docs/page")
               (:file "pages/important")
               (:file "pages/page")
               (:file "docs")))
