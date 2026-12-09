(define-module (cedb packages powershell)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages ncurses)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages tls)
  #:use-module (gnu packages icu4c)
  #:use-module (gnu packages kerberos)
  #:use-module (gnu packages elf))


(define %powershell-bin-version "7.7.1")
(define %powershell-bin-hash "1svrvqnr66a8n1qb9gs8fw848m331h57nwrc957lvg0xwn0qqnm6")

(define-public powershell-bin
  (package
   (name "powershell-bin")
   (version %powershell-bin-version)
   (source
    (origin
     (method url-fetch)
     (uri (string-append "https://github.com/PowerShell/PowerShell/releases/download/v"
                         version
                         "/powershell-"
                         version
                         "-linux-x64.tar.gz"))
     (sha256 (base32 %powershell-bin-hash))))
   (build-system copy-build-system)
   (native-inputs (list patchelf))
   (inputs (list glibc (list gcc "lib") openssl icu4c mit-krb5 ncurses bash-minimal))
   (arguments
    (list
     #:strip-binaries? #f
     #:validate-runpath? #f
     #:install-plan
     #~'(("." "lib/powershell"))
     #:phases
     #~(modify-phases %standard-phases
         (replace 'unpack
           (lambda* (#:key source #:allow-other-keys)
             (mkdir "source")
             (chdir "source")
             (invoke "tar" "xf" source)))
         (add-after 'install 'patch-elf
           (lambda* (#:key inputs #:allow-other-keys)
             (let* ((dir (string-append #$output "/lib/powershell"))
                    (rpath (string-join
                            (cons dir
                                  (map (lambda (lib)
                                         (dirname (search-input-file inputs lib)))
                                       '("/lib/libstdc++.so"
                                         "/lib/libssl.so"
                                         "/lib/libicuuc.so"
                                         "/lib/libgssapi_krb5.so")))
                            ":"))
                    (ld (search-input-file inputs "/lib/ld-linux-x86-64.so.2")))
               (invoke "patchelf" "--set-interpreter" ld (string-append dir "/pwsh"))
               (for-each (lambda (file)
                           (invoke "patchelf" "--set-rpath" rpath file))
                         (cons (string-append dir "/pwsh")
                               (find-files dir "\\.so$"))))))
         (add-after 'patch-elf 'install-launcher
           (lambda* (#:key inputs #:allow-other-keys)
             (let* ((pwsh (string-append #$output "/lib/powershell/pwsh"))
                    (bin (string-append #$output "/bin"))
                    (launcher (string-append bin "/pwsh")))
               (chmod pwsh #o755)
               (mkdir-p bin)
               (call-with-output-file launcher
                 (lambda (port)
                   (format port "#!~a
export TERMINFO=\"${TERMINFO:-~a}\"
exec ~a \"$@\"~%"
                           (search-input-file inputs "/bin/sh")
                           (search-input-directory inputs "/share/terminfo")
                           pwsh)))
               (chmod launcher #o755)))))))
   (supported-systems '("x86_64-linux"))
   (properties '((substitutable? . #f)))
   (home-page "https://microsoft.com/Powershell")
   (synopsis "")
   (description "")
   (license license:expat)))
