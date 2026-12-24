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

;; TODO write *run-write* macro to log values without let binding everything

(define %logging #f)


(define (main args)
  (let* ((option-spec '((package-spec (single-char #\p) (value #t))))
         (options (getopt-long args option-spec))
         (package-spec (option-ref options 'package-spec "hello-trace-2"))
         (pkg (specification->package package-spec)))
    (if (not pkg)
        (format #t "Couldn't find package from spec: ~a\n" package-spec)
        (traverse pkg))))

(define (Po-file->dep-assoc filename)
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

(define (Po-files->deps-assoc Po-files)
  (append-map (lambda (file)
                ;; TODO handle dummy files
                (if (zero? (stat:size (stat file)))
                    '()
                    (Po-to-assoc file)))
              Po-files))

(define (deps-assoc->store-paths deps-assoc)
  (let ((store-includes (append-map (cut assoc-ref <> 'store-deps)
                                    deps-assoc)))
    (delete-duplicates (map direct-store-path store-includes))))

(define (store-deps->trace-paths deps)
  ;; take a store path and get a drv path
  (let* ((drv-files (with-store %store
                      (map (cut valid-derivers %store <>) deps)))
         ;; Get a drv *object* from drv file
         ;; TODO guard against empty drv-files
         (drvs (map read-derivation-from-file (map car drv-files))))
    (filter-map
     (lambda (drv)
       ;; Get drv's output path from output obj
       (let ((headers-output (assoc-ref (derivation-outputs drv)
                                        "trace-headers")))
         (and headers-output
              (derivation-output-path headers-output))))
     drvs)))

(define (traverse pkg)
  (letrec ((go
            (lambda (headers-path)
              (let* ((Po-files (find-files headers-path "\\.Po$"))
                     (deps (deps-assoc->store-paths (Po-files->deps-assoc Po-files)))
                     (up-trace-paths (store-deps->trace-paths deps)))
                (if (eq? '() up-trace-paths)
                    '()
                    ;; TODO build better datastructure
                    (cons deps (map go up-trace-paths)))))))

    (let ((headers-output (assoc-ref
                           (derivation-outputs (with-store %store
                                                 (run-with-store %store
                                                   (lower-object pkg))))
                           "trace-headers")))
      (if headers-output
          (go (derivation-output-path headers-output))
          (begin
            (format #t "Called with non traced package: ~a\n" pkg)
            #f)))))
