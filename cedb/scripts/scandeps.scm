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


(define %logging #f)

;; TODO merge deps-assoc into a set of deps
(define (main args)
  (let* ((option-spec '((package-spec (single-char #\p) (value #t))))
         (options (getopt-long args option-spec))
         (package-spec (option-ref options 'package-spec "hello-trace-2"))
         (pkg (specification->package package-spec)))
    (if (not pkg)
        (format #t "Couldn't find package from spec: ~a\n" package-spec)
        (traverse pkg))))

(define (traverse pkg)
  (let ((Po-files->deps-assoc
         (lambda (Po-files)
           (append-map (lambda (file)
                         ;; TODO handle dummy files
                         (if (zero? (stat:size (stat file)))
                             '()
                             (Po-to-assoc file)))
                       Po-files)))
        (xtract-store-deps-and-merge
         (lambda (deps-assoc)
           (delete-duplicates
            (append-map (cut assoc-ref <> 'store-deps) deps-assoc))))
        (store-deps->trace-paths
         (lambda (deps)
           (let ((drvs
                  (map read-derivation-from-file
                       ;; TODO check later
                       ;; for now map car drvs, just default to first one if multiple
                       (map car
                            (with-store %store
                              (map (cut valid-derivers %store <>) deps))))))
             (filter-map (lambda (drv)
                           (let ((headers-output (assoc-ref (derivation-outputs drv)
                                                            "trace-headers")))
                             (and headers-output
                                  (derivation-output-path headers-output))))
                         drvs)))))
    (letrec ((go
              (lambda (headers-path)
                (let* ((Po-files (find-files headers-path "\\.Po"))
                       (deps (xtract-store-deps-and-merge (Po-files->deps-assoc Po-files)))
                       (up-trace-paths (store-deps->trace-paths deps)))
                  (if (eq? '() up-trace-paths)
                      (begin
                        (format #t "BASE CASE\n")
                        #;(pretty-print up-trace-paths)
                        #f)
                      ;; TODO build better datastructure
                      (cons deps (map go up-trace-paths)))))))
      (let ((init (assoc-ref (derivation-outputs (with-store %store
                                                   (run-with-store %store
                                                     (lower-object pkg))))
                             "trace-headers")))

        (if init
            (begin
              (pretty-print init)
              (go init))
            (format #t "Called with non traced package: ~a\n" pkg))))))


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
