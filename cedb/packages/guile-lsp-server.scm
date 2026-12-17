(define-module (cedb packages guile-lsp-server)
  #:use-module (gnu packages guile)
  #:use-module (gnu packages guile-xyz)
  #:use-module (gnu packages base)
  #:use-module (guix download)
  #:use-module (guix utils)
  #:use-module (guix packages)
  #:use-module (guix gexp))

(define-public guile-irregex-skipcheck
  (package
    (inherit guile-irregex)
    (arguments
     (substitute-keyword-arguments
         arguments
       ((#:phases phases #~%standard-phases)
        #~(modify-phases #$phases
            (delete 'check)
            (delete 'check-installed)))))))


(define-public guile-lsp-server-cedb
  ((package-input-rewriting
    `((,guile-3.0 . ,guile-3.0-latest)))
   (package
     (inherit guile-lsp-server)
     (name "guile-lsp-server-cedb")
     (propagated-inputs
      (modify-inputs propagated-inputs
        (replace "guile-irregex" guile-irregex-skipcheck))))))
