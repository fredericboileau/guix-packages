(define-module (cedb packages texlab)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages )
  #:use-module (guix download)
  #:use-module (guix build-system cargo))

(define-public texlab
  (package
    (name "texlab")
    (version "4.3.2")
    (source
     (origin
       (method url-fetch)
       (uri (crate-uri "texlab" version))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0laxg7qprbixp20cqdy824vrxq692c2x92aqigw5a84s0b69dbrn"))))
    (build-system cargo-build-system)
    (arguments (list #:install-source? #f #:tests? #f))
    (inputs (cargo-inputs 'texlab #:module '(cedb packages rust-crates)))
    (home-page "https://github.com/latex-lsp/texlab")
    (synopsis "LaTeX Language Server")
    (description "This package provides @code{LaTeX} Language Server.")
    (license license:gpl3)))

