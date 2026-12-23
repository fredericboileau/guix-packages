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

;; TODO merge deps-assoc into a set of deps
;; TODO recurse on deps-assoc store items
;;
(define (main args)
  (let* ((option-spec '((package-spec (single-char #\p) (value #t))))
         (options (getopt-long args option-spec))
         (package-spec (option-ref options 'package-spec "hello-trace-2"))
         (Po-files (get-package-spec-headers package-spec))
         (deps-assoc
          (append-map (lambda (file)
                        (if (zero? (stat:size (stat file)))
                            '()
                            (Po-to-assoc file)))
                      Po-files))
         (merged-deps
          (delete-duplicates
           (append-map (lambda (x) (assoc-ref x 'store-deps))
                       deps-assoc))))
    (pretty-print merged-deps)))

(define (traverse package-spec)
  (let ((Po-files->deps-assoc
         (lambda (Po-files)
           (append-map (lambda (file)
                         (if (zero? (stat:size (stat file)))
                             '()
                             (Po-to-assoc file)))
                       Po-files)))
        (merge-deps
         (lambda (deps-assoc)
           (delete-duplicates
            (append-map (lambda (x) (assoc-ref x 'store-deps))
                        deps-assoc)))))
    (let ((init (merge-deps
                 (Po-files->deps-assoc
                  (get-package-spec-headers package-spec)))))
      ;; (cons merged-deps
      ;; (map recurse (map get-spec merged-deps)))
      (lambda (x) (x)))))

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
           (newline-index (string-index contents #\newline))
           (colon-index (string-index contents #\:)))
        (if (not (and newline-index colon-index))
            ;; TODO return compiled false for VEX
            '()
            (let* ((targets (string-tokenize (substring contents 0 colon-index)))
                   (deps (string-tokenize (substring (substring contents 0 newline-index)
                                                     (+ 1 colon-index)))))
              (receive (store-deps intree-deps)
                  (partition (cut string-prefix? "/gnu/store" <>) deps)
                (map (cut cons <> `((store-deps . ,store-deps)
                                    (intree-deps . ,intree-deps)))
                     targets))))))))
