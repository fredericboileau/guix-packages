(define-module (cedb packages llpp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix git-download)
  #:use-module (guix utils)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix build-system gnu)
  #:use-module (gnu packages)
  #:use-module (gnu packages base)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages pdf)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages web)
  #:use-module (gnu packages image)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages ocaml))

(define-public llpp
  (let ((commit "7ff3c95e1351862f0cf84b286252aa3f7e174f65")
        (revision "0"))
    (package
      (name "llpp")
      (version (git-version "43" revision commit))
      (source
       (origin
         (method git-fetch)
         (uri (git-reference
                (url "https://repo.or.cz/llpp.git")
                (commit commit)))
         (file-name (git-file-name name version))
         (sha256 (base32 "0y3x3hdyi3gy539d1m6npgn23d7h62r0ar9dp2gzbgw1kg4yn4r4"))
         (patches
          (search-patches "cedb/patches/llp-fixes.patch"))))
      (build-system gnu-build-system)
      (arguments
       (list #:tests? #f
             #:phases
             #~(modify-phases %standard-phases
                 (delete 'configure)
                 (replace 'build
                   (lambda _
                     (invoke "bash" "build.bash" "build")))
                 (replace 'install
                   (lambda _
                     (install-file "build/llpp" (string-append #$output "/bin")))))))
      (native-inputs (list ocaml-5.3 pkg-config))
      (inputs (list mupdf freetype harfbuzz gumbo-parser
                    jbig2dec libglvnd libjpeg-turbo openjpeg))
      (synopsis "")
      (description "")
      (license license:gpl3)
      (home-page ""))))
