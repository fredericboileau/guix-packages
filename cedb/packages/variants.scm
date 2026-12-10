(define-module (cedb packages variants)
  #:use-module (gnu packages base)
  #:use-module (guix download)
  #:use-module (guix utils)
  #:use-module (guix packages)
  #:use-module (guix gexp))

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
