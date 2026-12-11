---
(:title "Hot-Reload"
 :tags ("beta"))
---

To enable hot-reload, you can call the `sta6:watch` function:

    (defpackage #:example
      (:use #:cl)
      (:export #:main #:watch))

    (defun example:main ()
      (sta6:build))

    (defun example:watch ()
      (sta6:watch "example"))

Then, you can simply call the `example:watch` function:

    sbcl --noinform \
         --noprint \
         --non-interactive \
         --eval '((lambda ()
                   (require :asdf)
                   (load "~/quicklisp/setup.lisp")
                   (push #p"./" asdf:*central-registry*)))' \
         --eval '(ql:quickload :example)' \
         --eval '(example:watch)'

However, the current state of `sta6` does not provide a complete solution.

That is, the `sta6:watch` function only listens to `*.lisp` file changes, it also does not reload the browser automatically, yet.
