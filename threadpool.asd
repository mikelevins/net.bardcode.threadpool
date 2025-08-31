;;;; ***********************************************************************
;;;;
;;;; Name:          threadpool.asd
;;;; Project:       a simple, low-overhead threadpool implementation
;;;; Purpose:       system definition
;;;; Author:        mikel evins
;;;; Copyright:     2025 by mikel evins
;;;;
;;;; ***********************************************************************

(in-package :cl-user)

(require :asdf)

(asdf:defsystem #:threadpool
  :serial t
  :description "a simple, low-overhead threadpool implementation"
  :author "mikel evins <mevins@me.com>"
  :license "Apache 2.0"
  :version (:read-file-form "version.lisp")
  :depends-on (
               :bordeaux-threads ; [MIT] https://github.com/sionescu/bordeaux-threads
               )
  :components ((:module "src"
                :serial t
                :components ((:file "package")
                             (:file "threadpool")
                             ))))

#+repl (asdf:load-system :threadpool)
#+repl (time (threadpool::demo-threadpool 2))
#+repl (time (threadpool::demo-threadpool 10))
