(define-module (cedb packages variants)
  #:use-module (gnu packages base)
  #:use-module (gnu packages curl)
  #:use-module (gnu packages nss)
  #:use-module (guix build-system gnu)
  #:use-module (guix download)
  #:use-module (guix utils)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix build utils)
  #:use-module (srfi srfi-26)
  #:use-module (gnu packages librewolf)
  #:use-module (guix build-system copy))

(define %logging #f)

;; First unsuccessful attempts kept for illustration
(define-public hello-trace
  (package
    (inherit hello)
    (name "hello-trace")
    (version "2.2")
    (source (origin
              (method url-fetch)
              (uri (string-append "mirror://gnu/hello/hello-" version
                                  ".tar.gz"))
              (sha256
               (base32
                "0lappv4slgb5spyqbh6yl5r013zv72yqg2pcl30mginf3wdqd8k9"))))
    (arguments
     (substitute-keyword-arguments arguments
       ((#:make-flags flags #~(list))
        #~(cons "CC=gcc -H" #$flags))))))

(define-public hello-trace-2
  (package
    (inherit hello)
    (name "hello-trace-2")
    (arguments
     (substitute-keyword-arguments
         arguments
       ((#:modules modules %default-gnu-modules)
        `((srfi srfi-26) . ,modules))
       ((#:phases phases #~%standard-phases)
        #~(modify-phases #$phases
            (add-after 'build 'get-headers
              (lambda _
                (mkdir-p #$output:trace-headers)
                (let* ((dep-dirs
                        ;; drop 2 because leading ./
                        (map (cut string-drop <> 2)
                             ;; regex needs ^ anchor in general, libcrypt has Makefile.deps for example
                             (find-files "." "^\\.deps$" #:directories? #t))))
                  (for-each (cut format #t "~a\n" <>) dep-dirs)
                  (for-each
                   (lambda (dep-dir)
                     (copy-recursively dep-dir
                                       (string-append #$output:trace-headers "/" dep-dir)))
                   dep-dirs))))))))))

(define-public coreutils-trace
  (package
    (inherit coreutils)
    (name "coreutils-trace")
    (version "9.1")
    (outputs (cons "trace-headers" (package-outputs coreutils)))
    (arguments
     (substitute-keyword-arguments
         arguments
       ((#:tests? _ #f) #f)
       ((#:phases phases #~%standard-phases)
        #~(modify-phases #$phases
            (add-before 'build 'set-tracing
              (lambda _
                (mkdir #$output:trace-headers)
                (setenv "SUNPRO_DEPENDENCIES" #$output:trace-headers)))))))))


(define-public coreutils-trace-2
  (package
    (inherit coreutils)
    (name "coreutils-trace-2")
    (version "9.1")
    (outputs (cons "trace-headers" (package-outputs coreutils)))
    (arguments
     (substitute-keyword-arguments
         arguments
       ((#:tests? _ #f) #f)
       ((#:phases phases #~%standard-phases)
        #~(modify-phases #$phases
            (add-after 'build 'get-headers
              (lambda _
                                        ;(mkdir-p #$output:trace-headers)
                (let ((depfiles (find-files "." ".deps")))
                  (map (lambda (f) (format #t "~a\n" f)) depfiles)
                  (map (lambda (f) (copy-recursively f #$output:trace-headers)) depfiles))))))))))

;; Attempt that seems to lead to success
(define (transform pkg)
  (let ((get-headers-phase
         #~(lambda _
             (mkdir-p #$output:trace-headers)
             (let* ((dep-dirs
                     ;; drop 2 because leading ./
                     (map (cut string-drop <> 2)
                          ;; regex needs ^ anchor in general,
                          ;; libcrypt has Makefile.deps for example
                          (find-files "." "^\\.deps$" #:directories? #t))))
               (for-each (cut format #t "~a\n" <>) dep-dirs)
               ;; copy all those in trace-headers output with full dir structure
               (for-each (lambda (dep-dir)
                           (copy-recursively dep-dir
                                             (string-append #$output:trace-headers
                                                            "/"
                                                            dep-dir)))
                         dep-dirs)))))

    (if (or
         ;; guard against non gnu, we only know how to extract depinfo
         ;; from autotools .deps directories with .Po files so far
         (not (eq? gnu-build-system
                   (package-build-system pkg)))
         ;; don't go too "low" in the package tree
         ;; cut? is not enough it prevents the node's /inputs/
         (member pkg (map cadr (%final-inputs)))
         ;; guard against leaks not convered by %final-inputs, llm suggested
         ;; if implicit-inputs set to false explicityly, most likely there
         ;; is fuckery of individually adding packages from the toolchain
         ;; instead of regular build-system style which means we are too low
         (let ((implicit-inputs-values
                (member #:implicit-inputs? (package-arguments pkg))))
           (and implicit-inputs-values
                (eq? #f (cadr implicit-inputs-values)))))
        ;; guard activates, return unchanged
        pkg
        ;; we can transform
        (package/inherit pkg
          (name (string-append (package-name pkg) "-trace-transform"))
          (outputs (cons "trace-headers" (package-outputs pkg)))
          (arguments
           (substitute-keyword-arguments arguments
             ;; for cut fn (not to be confused with cut?) in get-headers-phase
             ((#:modules modules %default-gnu-modules)
              `((srfi srfi-26) . ,modules))
             ;; skip for now, very long in bison
             ((#:tests? _ #f) #f)
             ((#:phases phases #~%standard-phases)
              #~(if (not (assoc-ref #$phases 'build))
                    ;; need a phase even if it does nothing because of declared output
                    (cons
                     `(nodeps-trace . ,(lambda _
                                         ;; need output even if empty
                                         (mkdir-p #$output:trace-headers)
                                         ;; put empty file to indicate not a failure
                                         (call-with-output-file
                                             (string-append #$output:trace-headers
                                                            "/"
                                                            "NODEPS")
                                           (lambda _ #t))))
                     #$phases)
                    ;; real work to gather headers
                    (modify-phases #$phases
                      (add-after 'build 'get-headers #$get-headers-phase))))))))))

(define-public curl-trace-transform
  (let ((cut? (lambda (pkg)
                (let ((result-pred
                       (or (member pkg (map cadr (%final-inputs)))
                           (let ((implicit-inputs-values
                                  (member #:implicit-inputs? (package-arguments pkg))))
                             (and implicit-inputs-values
                                  (eq? #f (cadr implicit-inputs-values)))))))
                  (and %logging
                       (format #t "~a: " (package-name pkg))
                       (format #t "skipped? ~a\n" result-pred))
                  result-pred))))
    ((package-mapping transform cut?) curl)))

;; to test when there is no 'build phase
(define-public nss-certs-trace-transform
  ((package-mapping transform) nss-certs))
