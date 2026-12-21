(define-module (cedb scripts scandeps)
  #:use-module (ice-9 pretty-print)
  #:use-module (srfi srfi-26)
  #:use-module (gnu packages)
  #:use-module (ice-9 getopt-long)
  #:use-module (guix store)
  #:use-module (guix gexp)
  #:use-module (guix derivations)
  #:use-module (guix build utils)
  #:export (main))


(define (main args)
  (let* ((option-spec '((package-spec
                         (single-char #\v)
                         (value #t))))
         (options (getopt-long args option-spec))
         (package-spec (option-ref options 'package-spec "hello-trace-2"))
         (package (specification->package package-spec))
         (drv (with-store %store
                (run-with-store %store
                  (lower-object package))))
         (headers-path (derivation-output-path
                        (assoc-ref (derivation-outputs drv)
                                   "trace-headers"))))
    (write headers-path)
    (newline)
    (let ((files (find-files headers-path "\\.Po$" #:directories? #t)))
      (map (cut write <>) files))))
