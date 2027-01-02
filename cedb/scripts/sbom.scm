(define-module (cedb scripts sbom)
  #:use-module (ice-9 pretty-print) #:use-module (ice-9 getopt-long)
  #:use-module (srfi srfi-26)
  #:use-module (gnu packages)
  #:use-module (guix packages)
  #:use-module (guix store)
  #:use-module (guix derivations)
  #:export (main))

(define (main args)
  (let* ((option-spec '((package-spec (single-char #\p) (value #t))))
         (options (getopt-long args option-spec))
         (package-spec (option-ref options 'package-spec "curl-trace-transform"))
         (pkg (specification->package package-spec)))
    (let ((tbl (get-inputs-dag pkg)))
      (pretty-print (hash-map->list cons tbl)))))

(define (pkg->runtime-refs pkg)
  (with-store %store
    (references %store
                (package-output %store pkg))))

;; TODO
;; - key by ref not by drv
;; - nodes -> structs populated by drv info and
;; - only one with-store
(define (get-inputs-dag pkg)
  (let ((tbl (make-hash-table)))
    (letrec ((go
              (lambda (runtime-ref)
                (unless (hash-ref tbl runtime-ref)
                  (let* ((drv-file
                          (with-store %store
                            (car (valid-derivers %store runtime-ref))))
                         (drv (read-derivation-from-file drv-file))
                         (refs (filter (lambda (r) (not (equal? runtime-ref r )))
                                       (with-store %store (references %store runtime-ref)))))
                    (hash-set! tbl runtime-ref refs)
                    (for-each go refs))))))
      (begin (for-each go (pkg->runtime-refs pkg)) tbl))))
