(define-module (cedb packages ai)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages elf))

(define license:nonfree
  (let ((license (@@ (guix licenses) license)))
    (lambda (uri)
      (license "Nonfree" uri "This is a nonfree license. Check the uri for details."))))


(define %claude-code-version "2.1.311")
(define %claude-code-hash "1nls93l0nda99kyxzfxz6s80y0a7x09nci2zy7m5k0a9d761zp46")


(define-public claude-code
  (package
   (name "claude-code")
   (version %claude-code-version)
   (source
    (origin
     (method url-fetch)
     (uri (string-append "https://downloads.claude.ai/claude-code-releases/"
                         version "/linux-x64/claude"))
     (file-name (string-append name "-" version))
     (sha256 (base32 %claude-code-hash))))
   (build-system copy-build-system)
   (arguments
    (list
     #:strip-binaries? #f
     #:validate-runpath? #f
     #:install-plan
     #~'(("claude" "bin/"))
     #:phases
     #~(modify-phases
        %standard-phases
        (replace 'unpack
                 (lambda* (#:key source #:allow-other-keys)
                   (copy-file source "claude")
                   (chmod "claude" #o755)))
        (add-after 'install 'patch-elf
                   (lambda* (#:key inputs #:allow-other-keys)
                     (let ((bin (string-append #$output "/bin/claude"))
                           (ld (search-input-file inputs "/lib/ld-linux-x86-64.so.2")))
                       (invoke "patchelf" "--set-interpreter" ld bin))))
        (add-after 'patch-elf 'wrap-claude
                   (lambda _
                     (wrap-program (string-append #$output "/bin/claude")
                                   '("DISABLE_UPDATES" = ("1"))
                                   '("DISABLE_AUTOUPDATEER" = ("1"))))))))
   (native-inputs (list patchelf))
   (inputs (list bash-minimal glibc))
   (supported-systems '("x86_64-linux"))
   (properties '((substitutable? . #f)))
   (home-page "https://code.claude.com/docs")
   (synopsis "Agentic coding tool for the terminal")
   (description "Claude Code is Anthropic's agentic coding tool. It reads and edits the
                code base, runs commands and handles git workflows from natural language
                instructions. Updates of this package come from the channel; the built-in
                updater is disabled. The binary is not patched for Guix, run it in an FHS
                container (@code{guix shell --container --emulate-fhs}).")
   (license (license:nonfree
             "https://code.claude.com/docs/en/legal-and-compliance"))))
