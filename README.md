# net.bardcode.threadpool

A simple, low-overhead threadpool implementation

Tested in SBCL. Uses Bordeaux Threads.

## Usage

1. (asdf:load-system :threadpool)
2. (time (threadpool::demo-threadpool 2))
3. (time (threadpool::demo-threadpool 10))

See the example at the bottom of src/threadpool.lisp for more
information.

