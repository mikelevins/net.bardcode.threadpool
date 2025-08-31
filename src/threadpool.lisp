;;;; ***********************************************************************
;;;;
;;;; Name:          threadpool.lisp
;;;; Project:       threadpool
;;;; Purpose:       threadpool implementation
;;;; Author:        mikel evins
;;;; Copyright:     2025 by mikel evins
;;;;
;;;; ***********************************************************************

(in-package :threadpool)

(defclass threadpool ()
  ((threads :accessor threads :initform nil :initarg :threads)
   (job-queue :reader job-queue :initform (make-array 0 :adjustable t :fill-pointer 0))
   (job-queue-lock :reader job-queue-lock :initform (make-lock "job-queue-lock"))
   (job-available :reader job-available :initform (make-condition-variable :name "job-available"))
   (shutdown? :accessor shutdown? :initform nil)
   (active-jobs :accessor active-jobs :initform 0)
   (active-jobs-lock :reader active-jobs-lock :initform (make-lock "active-jobs-lock"))))

(defun make-threadpool (&optional (worker-count 4))
  "Create a new threadpool with number of threads equal to WORKER-COUNT."
  (let ((pool (make-instance 'threadpool)))
    (setf (threads pool)
          (loop for i from 0 below worker-count
                collect (make-thread (lambda () (worker-thread-loop pool))
                                     :name (format nil "worker-~X" (random most-positive-fixnum)))))
    pool))

(defmethod worker-thread-loop ((pool threadpool))
  "The main worker loop: waits for functions to be submitted and executes each in an available thread."
  (loop
   ;; get the next submitted job; block if there isn't one
   (let ((job (get-next-job pool)))
     ;; if get-next-job returns nil then we are shutting down
     (when (null job)(return))
     
     ;; Otherwise, increment the active job count
     (with-lock-held ((active-jobs-lock pool))
       (incf (active-jobs pool)))
     
     ;; Then execute the job with error handling
     (handler-case (funcall job)
       (error (e)
         ;; TODO: consider signaling a condition here
         (format *error-output* "Error in threadpool job: ~A~%" e)))
     
     ;; If we get here, decrement the active job count
     (with-lock-held ((active-jobs-lock pool))
       (decf (active-jobs pool))))))

(defmethod get-next-job ((pool threadpool))
  "Get the next job from the queue, blocking is none is available, or, if shutting down, return nil."
  (with-lock-held ((job-queue-lock pool))
    (loop
     ;; If we're shutting down and there are no jobs left, return nil
     (when (and (shutdown? pool)
                (zerop (length (job-queue pool))))
       (return nil))
     
     ;; If there are jobs available, return the next one
     (when (plusp (length (job-queue pool)))
       (return (vector-pop (job-queue pool))))
     
     ;; If shutting down and no jobs, return nil
     (when (shutdown? pool)
       (return nil))
     
     ;; Otherwise, block waiting for a job to become available
     (condition-wait (job-available pool) (job-queue-lock pool)))))


(defmethod submit-job ((pool threadpool)(job-function function))
  "Submit a function to the thread pool for execution."
  (when (shutdown? pool)
    (error "Cannot submit job to shutdown thread pool"))
  (with-lock-held ((job-queue-lock pool))
    (vector-push-extend job-function (job-queue pool))
    (condition-notify (job-available pool))))


(defmethod shutdown-pool! ((pool threadpool) &key (wait t))
  "Shut down POOL. If WAIT is true, wait for all existing threads to finish."
  (with-lock-held ((job-queue-lock pool))
    (setf (shutdown? pool) t)
    ;; Wake up all waiting threads
    (loop repeat (length (threads pool))
          do (condition-notify (job-available pool))))
  (when wait
    (dolist (thread (threads pool))
      (join-thread thread))))


(defmethod threadpool-active? ((pool threadpool))
  "Check whether POOL is active (that is, not shut down)."
  (not (shutdown? pool)))

;;; ---------------------------------------------------------------------
;;; Example
;;; ---------------------------------------------------------------------

(defun demo-threadpool (&optional (threadcount 3))
  (let ((pool (make-threadpool threadcount)))
    (format t "Created a threadpool with ~D workers~%" threadcount)
    
    ;; Submit 10 test jobs
    (dotimes (i 10)
      (submit-job pool 
                  (lambda ()
                    (let ((job-id i))
                      (format t "Job ~D starting on thread ~A~%" 
                              job-id (thread-name (current-thread)))
                      (sleep (+ 0.5 (random 1.0))) ; Simulate work
                      (format t "Job ~D completed~%" job-id)))))
    
    (format t "Submitted 10 jobs~%")
    
    ;; Let the jobs run for a bit
    (sleep 3)
    
    ;; Submit 3 more jobs
    (dotimes (i 3)
      (submit-job pool 
                  (lambda ()
                    (let ((job-id (+ i 100)))
                      (format t "Late job ~D executed~%" job-id)))))
    
    ;; Shut down and wait for completion
    (format t "Shutting down pool...~%")
    (shutdown-pool! pool)
    (format t "All jobs completed~%")))

#+repl (time (demo-threadpool) 2)
