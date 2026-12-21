(define-module (cedb scripts scandeps)
  #:use-module (gnu packages)
  #:use-module (ice-9 getopt-long)
  #:export (main))


(define (main args)
  (let* ((option-spec '((package-spec
                         (single-char #\v)
                         (value #t))))
         (options (getopt-long args option-spec))
         (package-spec (option-ref options 'package-spec "hello-trace-2")))
    (write package-spec)
    (newline)
    (write (%package-module-path))
    (newline)
    (write (specification->package package-spec))
    (newline)
    (write (specification->package "icecat"))))
