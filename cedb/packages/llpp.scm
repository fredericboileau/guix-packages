(define-module (cedb packages llpp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix git-download)
  #:use-module (guix utils)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix build-system gnu)
  #:use-module (gnu packages)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages ocaml)
  #:use-module (gnu packages pdf)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xorg))

(define-public llpp
  (let ((commit "675e3672cfd88f9047fec54457004fb86c85e1aa")
        (revision "92"))
    (package
      (name "llpp")
      (version (git-version "35" revision commit))
      (source
       (origin
         (method git-fetch)
         (uri (git-reference
                (url "https://repo.or.cz/llpp.git")
                (commit commit)))
         (file-name (git-file-name name version))
         (sha256 (base32 "1hqizp6p2blfzpvcppqvy9r2gln74g1l95gq6bx105vkisqfzwg0"))
         ;; Build against the system's shared mupdf and OCaml instead of
         ;; fetching and building both, and drop -Werror for link.c.
         (patches
          (search-patches "cedb/patches/llpp-system-libs.patch"))))
      (build-system gnu-build-system)
      (arguments
       (list #:tests? #f
             #:phases
             #~(modify-phases %standard-phases
                 (delete 'configure)
                 (replace 'build
                   (lambda _
                     (setenv "LLPP_VERSION" #$version)
                     (invoke "bash" "build.bash" "build")))
                 (replace 'install
                   (lambda _
                     (install-file "build/llpp"
                                   (string-append #$output "/bin"))))
                 ;; llpp runs xclip for copy and paste.  Baking its store
                 ;; path into the binary does not work: the bytecode data is
                 ;; compressed, so Guix would not see the reference.
                 (add-after 'install 'wrap-xclip
                   (lambda _
                     (wrap-program (string-append #$output "/bin/llpp")
                       `("PATH" prefix
                         (,(string-append #$(this-package-input "xclip")
                                          "/bin")))))))))
      (native-inputs (list ocaml-5.3 pkg-config))
      (inputs (list bash-minimal freetype libglvnd libx11 mupdf xclip))
      (home-page "https://repo.or.cz/llpp.git")
      (synopsis "Keyboard-driven PDF viewer based on MuPDF and OpenGL")
      (description
       "llpp is a document viewer built on MuPDF and drawn with OpenGL.  It is
driven mostly from the keyboard, keeps a continuous page layout, and supports
bookmarks, link following, text search and selection.")
      ;; The llpp code is in the public domain; the bundled LablGL is BSD-3.
      (license (list license:public-domain license:bsd-3)))))
