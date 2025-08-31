;;;; ***********************************************************************
;;;;
;;;; Name:          package.lisp
;;;; Project:       threadpool
;;;; Purpose:       package definitions
;;;; Author:        mikel evins
;;;; Copyright:     2025 by mikel evins
;;;;
;;;; ***********************************************************************

(in-package :cl-user)

(defpackage #:net.bardcode.threadpool
  (:nicknames #:threadpool)
  (:use #:cl #:bordeaux-threads)
  (:export
   #:get-next-job
   #:make-threadpool
   #:shutdown-pool!
   #:submit-job
   #:threadpool
   #:threadpool-active?))

