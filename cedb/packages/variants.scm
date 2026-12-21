(define-module (cedb packages variants)
  #:use-module (gnu packages base)
  #:use-module (guix build-system gnu)
  #:use-module (guix download)
  #:use-module (guix utils)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix build utils)
  #:use-module (srfi srfi-26)
  #:use-module (gnu packages librewolf)
  #:use-module (guix build-system copy)
  )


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
     (substitute-keyword-arguments
         arguments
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
                (let* ((dep-dirs (find-files "." "\\.deps$" #:directories? #t)))
                  (map (cut format #t "~a\n" <>) dep-dirs)
                  (map (cut copy-recursively <> #$output:trace-headers) dep-dirs))))))))))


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
