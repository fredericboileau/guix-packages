(define-module (cedb scripts scandeps)
  #:use-module (ice-9 pretty-print)
  #:use-module (srfi srfi-26)
  #:use-module (ice-9 textual-ports)
  #:use-module (ice-9 regex)
  #:use-module (srfi srfi-1)
  #:use-module (ice-9 receive)
  #:use-module (gnu packages)
  #:use-module (ice-9 getopt-long)
  #:use-module (guix store)
  #:use-module (guix gexp)
  #:use-module (guix derivations)
  #:use-module (guix build utils)
  #:export (main))


(define %logging #t)

;; TODO then recursively determine pacakge-def/derivation from paths??
;; then look for trace-headers outputs in them
;; if not present fall back to build time closure
;; last importnat step is merging the dag
(define (main args)
  (let* ((option-spec '((package-spec (single-char #\p) (value #t))))
         (options (getopt-long args option-spec))
         (package-spec (option-ref options 'package-spec "hello-trace-2"))
         (Po-files (get-package-spec-headers package-spec)))
    (and %logging
         (map (cut format #t "~a\n" <>) Po-files))
    (let ((deps-assoc
           (filter-map (lambda (file)
                         (if (zero? (stat:size (stat file)))
                             #f
                             (Po-to-assoc file)))
                       Po-files)))
      (pretty-print deps-assoc))))


(define (get-package-spec-headers package-spec)
  (let* ((package (specification->package package-spec))
         (drv (with-store %store
                          (run-with-store %store
                                          (lower-object package))))
         (headers-path (derivation-output-path
                        (assoc-ref (derivation-outputs drv)
                                   "trace-headers"))))
    (and %logging
         (format #t "package-spec=~a\n" package-spec)
         (format #t "headers-path=~a\n" headers-path))
    ;; defensive search, all files should be .Po
    (find-files headers-path "\\.Po$")))

(define (Po-to-assoc filename)
  (call-with-input-file filename
    (lambda (port)
      (let*
          ;; replace line continuations with spaces
          ((contents (regexp-substitute/global #f "\\\\\n"
                                               (get-string-all port)
                                               'pre " " 'post))
           (first-line (substring contents
                                  0
                                  (string-index contents #\newline))))
        (first-colon (string-index first-line #\:))
        (targets (string-tokenize (substring first-line 0 first-colon)))
        (deps (string-tokenize (substring first-line (+ 1 first-colon)))))
      (receive (store-deps intree-deps)
          (partition (cut string-prefix? "/gnu/store" <>) deps)
        (map (cut cons <> `((store-deps . ,store-deps)
                            (intree-deps . ,intree-deps)))
             targets)))))
