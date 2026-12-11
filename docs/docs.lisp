(defpackage #:docs
  (:use #:cl)
  (:export #:main #:watch))

(defun docs:main ()
  (setf 3bmd-code-blocks:*code-blocks* t)
  (sta6:build))

(defun docs:watch ()
  (setf 3bmd-code-blocks:*code-blocks* t)
  (sta6:watch "docs"))
