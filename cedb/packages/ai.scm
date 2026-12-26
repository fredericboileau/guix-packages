(define-module (cedb packages ai)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix build-system copy)
  #:use-module (guix build-system gnu)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix utils)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages python)
  #:use-module (srfi srfi-26))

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
                                   '("DISABLE_AUTOUPDATER" = ("1"))))))))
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


;;; Mistral Vibe pins ~100 Python dependencies, most of them missing from
;;; Guix, so it is installed from the upstream lock as PyPI wheels on top of
;;; Guix's Python.  Regenerate the list with the PyPI metadata of the new
;;; version when bumping.

(define %mistral-vibe-version "3.2.9")

(define %mistral-vibe-wheels
  ;; (url base32-sha256), mistral-vibe itself first.
  '(
    ("https://files.pythonhosted.org/packages/70/46/b1b18c3f4247fb9713a902a4ab73f5f8c6e59aaa01cba62b6749f4009dba/mistral_vibe-3.2.9-cp312-abi3-manylinux_2_28_x86_64.whl"
     "13i6s1knmzpigphy2l8j30j8gnc0gbr1fprp9f6ck5zryh0wcxk8")
    ("https://files.pythonhosted.org/packages/30/a1/7e29d00f01fede44ffdc84099552720727f8bfda942fea79a4f7d5ef1294/agent_client_protocol-1.0.0-py3-none-any.whl"
     "1l6xhmhh2vn305yzigqkbiljq6ykd0k5l90mxqw1914pd4k1970p")
    ("https://files.pythonhosted.org/packages/78/b6/6307fbef88d9b5ee7421e68d78a9f162e0da4900bc5f5793f6d3d0e34fb8/annotated_types-0.7.0-py3-none-any.whl"
     "0lrab0f3lgvpbj79p178xd7cn6qkr2zz9w6lw3rw7fwg7asfh0hz")
    ("https://files.pythonhosted.org/packages/12/b8/4bd346e22b28902df4d651910f5242c28d84e4a5c2435ca5c3f797ed7e2e/anyio-4.15.1-py3-none-any.whl"
     "00figvy3w5r6b03b095l55y4zi64yzminwiifz4xwzx7z6xzslk1")
    ("https://files.pythonhosted.org/packages/64/b4/17d4b0b2a2dc85a6df63d1157e028ed19f90d4cd97c36717afef2bc2f395/attrs-26.1.0-py3-none-any.whl"
     "02f37822ygdqm0vhl9id7gkg8dnw5pk1zrx47hrxkfnz295aliy6")
    ("https://files.pythonhosted.org/packages/39/44/a46089266de32a0d809023b6bf31b80a1f26a46954446a7ce695a565cbea/authlib-1.9.1-py2.py3-none-any.whl"
     "16z6x6bnpy6vrva622p4nvjxlbnw48d4z60fabswnk8pwnqyi6wb")
    ("https://files.pythonhosted.org/packages/1a/39/47f9197bdd44df24d67ac8893641e16f386c984a0619ef2ee4c51fbbc019/beautifulsoup4-4.14.3-py3-none-any.whl"
     "1frmlw1wgrxrxjjk3li82j9xm61fb08a6avkay6svrh297jby609")
    ("https://files.pythonhosted.org/packages/b6/cc/b0b5b6b1ff4544bec3a702d5ad2e0badf22db296d16277a6ee59dabaffdc/brotli-1.2.1-cp312-cp312-manylinux2014_x86_64.manylinux_2_17_x86_64.whl"
     "0qccscbd460hkf461rgdd30vs2cczs2c3lq7ncg1vq557hbx17ab")
    ("https://files.pythonhosted.org/packages/fe/c4/cf76242a5da1410917107ff14551764aa405a5fd10cd10cf9a5ca8fa77f4/cachetools-7.0.6-py3-none-any.whl"
     "12vzbgwd7spkkc2hszag069kivawiwqjkp9c0h96y26kzmn9b52f")
    ("https://files.pythonhosted.org/packages/c4/51/29046e48f693c54e5b7412216d447a1d8362c9653148d98c02cdf65fa733/certifi-2026.10.19-py3-none-any.whl"
     "06qfcyl5z7wq3gyl18s8wjfpfaqwbc6gznwdh67ag6svri057ls2")
    ("https://files.pythonhosted.org/packages/b1/db/dceb9dd5b231e1da801793f8acc9f3c52a7e1afe40bb1aae37e02b0faad5/cffi-2.1.1-cp312-cp312-manylinux2014_x86_64.manylinux_2_17_x86_64.whl"
     "1ksxd39ldggybxq3xb0jbbv9yvjq3nnq77c126d4bllhyhi30if1")
    ("https://files.pythonhosted.org/packages/db/8f/61959034484a4a7c527811f4721e75d02d653a35afb0b6054474d8185d4c/charset_normalizer-3.4.7-py3-none-any.whl"
     "0ka0xwgw9g4rpbafrsyv1wcljbr8mmyja34hnj5iz5g7yp853kix")
    ("https://files.pythonhosted.org/packages/ae/44/c1221527f6a71a01ec6fbad7fa78f1d50dfa02217385cf0fa3eec7087d59/click-8.3.3-py3-none-any.whl"
     "04sn60a862zz7xy8lg0zkrqy6wdlbifv7zrn97x8jg03nfdl5gx2")
    ("https://files.pythonhosted.org/packages/cd/ba/d678e5bd329646ca51d3c92addbc77804e86d21f4b6b6a027218e6abb010/croniter-6.2.4-py3-none-any.whl"
     "0k9z9rbhjhc2ddrmlh4k9mf9rsx8yn5qzmx2a2hhap3s212dbwwf")
    ("https://files.pythonhosted.org/packages/99/e4/ba5202399aa2235159d532dc519186d11cca5e5a4b6c2968414c7f48b3ed/cryptography-51.0.0-cp311-abi3-manylinux2014_x86_64.manylinux_2_17_x86_64.whl"
     "1i4lsq566vl28z3kjjraqrcy0c5l7pja5yg86lp26ahhj4b3hxyk")
    ("https://files.pythonhosted.org/packages/cf/22/fdc2e30d43ff853720042fa15baa3e6122722be1a7950a98233ebb55cd71/eval_type_backport-0.3.1-py3-none-any.whl"
     "1a6z3w0prp86dw7qcas0hddm261m967sga2nkw9137syj10vd6i7")
    ("https://files.pythonhosted.org/packages/28/00/db89d339bc4ecdc8087fa7b8607ba22ffc27bf96286f340c9620bea428b3/filelock-4.2.1-py3-none-any.whl"
     "0i5f0mwwdkjwsfslp91fk9whsa13l51zih5g52x9nsw2kqp6dqkv")
    ("https://files.pythonhosted.org/packages/a0/61/5c78b91c3143ed5c14207f463aecfc8f9dbb5092fb2869baf37c273b2705/gitdb-4.0.12-py3-none-any.whl"
     "1kwvpnwzlqn1lkvld2a25vm4wjjmgiq3xk35cln9a02ljlakw1v7")
    ("https://files.pythonhosted.org/packages/6b/50/2a923c4dc02522ff9567f07c67ed1deca6d5fa9474f4708168b8088dfa37/gitpython-3.2.1-py3-none-any.whl"
     "0lrz69g9rgk8ppp4m9p5jxnb3vqbvy1754wj92lc2mc7m8r0hsyn")
    ("https://files.pythonhosted.org/packages/c7/96/147a2771ab655b9353781fb2f95c94eaf1d8576dccc991c1a61d0d355067/giturlparse-0.15.0-py2.py3-none-any.whl"
     "043g8kvazhqgl9ij33mn15jbjgdc6gjq61mkk6mmcwq37fcfdlkn")
    ("https://files.pythonhosted.org/packages/eb/a3/87fe9b7203ec2e56ea6a57c75e6d632eaf9487c7f7978cdad1d801bee0af/google_auth-2.62.0-py3-none-any.whl"
     "1wz38c5s1ffn1p643lii01ni5bdgzjlrglsrjx02ilaaxfd33x2g")
    ("https://files.pythonhosted.org/packages/b6/b0/be5d3329badb9230b765de6eea66b73abd5944bdeb5afb3562ddcd80ae84/googleapis_common_protos-1.74.0-py3-none-any.whl"
     "1d966hd30kbyv05fk1jxri2srdw1sapkrb0j7w753fqhhvvic8kh")
    ("https://files.pythonhosted.org/packages/04/4b/29cac41a4d98d144bf5f6d33995617b185d14b22401f75ca86f384e87ff1/h11-0.16.0-py3-none-any.whl"
     "11kcrcqlp99djdajvrnsngzn883pqbcs3z9jb7v3ppi2fnz8pkv3")
    ("https://files.pythonhosted.org/packages/7e/f5/f66802a942d491edb555dd61e3a9961140fd64c90bce1eafd741609d334d/httpcore-1.0.9-py3-none-any.whl"
     "0mdzl73j982lss7w7a20ns2482xlfa82644qxjfzqs06li30fh1d")
    ("https://files.pythonhosted.org/packages/af/c2/ce417c397afa5181f0e3c6ff01a4d01639414e1adef08730d97571297151/httpcore2-2.16.0-py3-none-any.whl"
     "0ky35m77qphahzdbvfm7klpg4q2ixsgjq64kmn2dj0i6kwqmhhsw")
    ("https://files.pythonhosted.org/packages/2a/39/e50c7c3a983047577ee07d2a9e53faf5a69493943ec3f6a384bdc792deb2/httpx-0.28.1-py3-none-any.whl"
     "1barpaw8as8xb7b2bsmzdmdbq5nqljlq5jhlz3xcgy0hq76gq2fr")
    ("https://files.pythonhosted.org/packages/7b/3d/2e4bc4fd1ef9770871669adb348d612a6e4786b303a23f9935b81c48dd60/httpx2-2.16.0-py3-none-any.whl"
     "16nl101vz6sbfp2hghiqp0qy9r501hqhq0jk5plnzn7815wmsb7x")
    ("https://files.pythonhosted.org/packages/b0/aa/0b7365d30fed43e7a3449aba1fe20a0a7174d9cf13e282af4e69ac825441/humanize-4.16.0-py3-none-any.whl"
     "07fhfk5myzpz5xvcaj2g2xnswbl347pqpvhfi2r9il099krv4gim")
    ("https://files.pythonhosted.org/packages/1e/5e/d4e9f1a599fb8e573b7b87160658329fbf28d19eac2718f51fc3def3aa5a/idna-3.18-py3-none-any.whl"
     "18j9x2fnijkp81f9ha1rpjldlprybi7y2zgqwdaq0s0bfaz2r5bz")
    ("https://files.pythonhosted.org/packages/7f/66/b15ce62552d84bbfcec9a4873ab79d993a1dd4edb922cbfccae192bd5b5f/jaraco.classes-3.4.0-py3-none-any.whl"
     "140pb07z1hpizxjfc3s74k4vb0wj1z777y3zbvhar37dddmq4qpn")
    ("https://files.pythonhosted.org/packages/f2/58/bc8954bda5fcda97bd7c19be11b85f91973d67a706ed4a3aec33e7de22db/jaraco_context-6.1.2-py3-none-any.whl"
     "0dcm6wv9mwjrj0m21mkx17hs0ywgg918p7b292p92p9dkavm10dz")
    ("https://files.pythonhosted.org/packages/fd/c4/813bb09f0985cb21e959f21f2464169eca882656849adf727ac7bb7e1767/jaraco_functools-4.4.0-py3-none-any.whl"
     "0xli1gra3g4sk3f3qyq88k6mcarvn2799j07yfdqv0awyhv1xv4y")
    ("https://files.pythonhosted.org/packages/b2/a3/e137168c9c44d18eff0376253da9f1e9234d0239e0ee230d2fee6cea8e55/jeepney-0.9.0-py3-none-any.whl"
     "10r6335pilgiz4k6wydskfkixf0i5rd3drcmasjc0vy1412p3rcp")
    ("https://files.pythonhosted.org/packages/df/9f/934db284aa22f37af59708e382903860d4b81329c137b1b0ed2745daeb65/joserfc-1.7.7-py3-none-any.whl"
     "0b6bq1mwizbgj8wcn4qff8kcq9lqjqr8ydf02hpq1g3qmgxrr5q6")
    ("https://files.pythonhosted.org/packages/76/79/524d5f481ffd5095dd8fdf273bc410214d1a2bb19e6c9a3f379071f1cfc4/jsonpatch-1.48-py3-none-any.whl"
     "0qqbwh608sd2a8355685qxym4xc8rzva0g63774pn2wl0vq2b7rq")
    ("https://files.pythonhosted.org/packages/28/50/1a313fb700526b134c71eb8a225d8b83be0385dbb0204337b4379c698cef/jsonpath_python-1.1.5-py3-none-any.whl"
     "0jyba5rl6kbvggs8m9cl3li80130a17ci0m7r5v5x9kh9m01a0x6")
    ("https://files.pythonhosted.org/packages/72/07/3c953fceee478798f6bdf7b39e0da0793f437e8b5f9e9e1360fba32fb25c/jsonpointer-3.12-py3-none-any.whl"
     "06bzdiycq84dm8zzb8qm5zcwbiyllhqbzqa947krlwg2bqrr3ww9")
    ("https://files.pythonhosted.org/packages/69/90/f63fb5873511e014207a475e2bb4e8b2e570d655b00ac19a9a0ca0a385ee/jsonschema-4.26.0-py3-none-any.whl"
     "1kjhmcnmylpvznwdwwzvb6an41jzlz1v8r3y73w01lmqcd9g32fl")
    ("https://files.pythonhosted.org/packages/41/45/1a4ed80516f02155c51f51e8cedb3c1902296743db0bbc66608a0db2814f/jsonschema_specifications-2025.9.1-py3-none-any.whl"
     "1zn61hhky48v2lw2h3qan2cgy6x4m3yjji54mkn7dvhi7bp2z04q")
    ("https://files.pythonhosted.org/packages/81/db/e655086b7f3a705df045bf0933bdd9c2f79bb3c97bfef1384598bb79a217/keyring-25.7.0-py3-none-any.whl"
     "17v8wbazhhsf9m06mndfzgdjslvw8yd60l78cv0r15hlbwchnjmy")
    ("https://files.pythonhosted.org/packages/04/10/fa543d484e8b1199243fe20eedd02cc5af050edebce98a7293a5773df592/markdownify-1.2.3-py3-none-any.whl"
     "1flhwbix9msx64jmr6w3rfbniibpdyxqapyy1w1hjh6ivyza12d1")
    ("https://files.pythonhosted.org/packages/20/d7/4a2878f128df729db3ca04e71bfce26405cc2e0c9ebe19c592feeb4c61b9/mcp-2.3.0-py3-none-any.whl"
     "0xr39drv3fa10mg1za5a9hqs5msl01x8g8rimvl56r6ii704836x")
    ("https://files.pythonhosted.org/packages/ce/48/32583066b155bb5d4507e7887dc88ee23118cc4de8e2a12870c49719e2a8/mcp_types-2.3.0-py3-none-any.whl"
     "07frfspkla6ykhybxm11b460kwcm8fipils0msnhdayzmsyzv3ln")
    ("https://files.pythonhosted.org/packages/66/b0/43acc83d395c1780de84ada2b94776a3b7fabd79f2de398f9057cd609446/miniaudio-1.73-cp312-cp312-manylinux_2_24_x86_64.manylinux_2_28_x86_64.whl"
     "1cm375aw0j881s8gc0dimaaa0i54z3fm7p5fyks44hffmc5kmagy")
    ("https://files.pythonhosted.org/packages/ce/99/d658c482f3054895c10969abd54fd6e42e8279615d45e29007021793ab03/mistralai-3.5.0-py3-none-any.whl"
     "1dp42b4s2sp89d74xm58cxxyl8z06026bx09bm0bsy6q73a7x0s1")
    ("https://files.pythonhosted.org/packages/ff/f8/7bea7d5936b075e9c624ed569b1f10922af175300a0af74cfcc1249654d4/mistralai_otel_observability-0.6.1-py3-none-any.whl"
     "0kd0swf213kbdmaglx9a5ajk5xmi0brh9w565bmmmk5k2ig76rw0")
    ("https://files.pythonhosted.org/packages/2b/9c/96a9f6b088b1a47d01c8b97be1e0ac72a0916a1bb54296efec4a1c3ac436/mistralai_vibe_harness-0.1.53-cp312-abi3-manylinux_2_28_x86_64.whl"
     "07klmp3d40i5n70p8sc9haj8zsilvly89rw75qama7ln34bp3zav")
    ("https://files.pythonhosted.org/packages/cb/98/6af411189d9413534c3eb691182bff1f5c6d44ed2f93f2edfe52a1bbceb8/more_itertools-11.0.2-py3-none-any.whl"
     "1r0jx537q7mffzxgy63cnj92wbwhq0dn2v1wcj8zc0cbh5gv6dbf")
    ("https://files.pythonhosted.org/packages/1e/41/f7dcf80b81ee8e71c1a2b59f14208bc723edbd89ed027a73b175abf6348e/opentelemetry_api-1.45.1-py3-none-any.whl"
     "1yzdzn3nqjwbwrp8q94iq3najcskbiw3r1kg62y49bl8lppm65dk")
    ("https://files.pythonhosted.org/packages/04/69/6af86ff66492b481c6a4c05dcfd68beb47ed8ba046440a26a2aac76b95c7/opentelemetry_exporter_http_transport-0.66b1-py3-none-any.whl"
     "1gwjlkw6f08fh4vz3yyqfkbi9l46pp3mdpn757ax5yg7vr5l159g")
    ("https://files.pythonhosted.org/packages/fc/39/8c23d67665c762aa51840fa06f86e902e8f6f1693bc8d7e3d98cd6e2f753/opentelemetry_exporter_otlp_common-0.66b1-py3-none-any.whl"
     "1s9yv1xhqkcrh30q0ghnyayl7hkj4fhzzizxyfgp5jx7qf98bzq0")
    ("https://files.pythonhosted.org/packages/84/aa/92f225d353904e7f70b8b3e3c1b02db0cf56f744c2e83c581dc372e78873/opentelemetry_exporter_otlp_proto_common-1.45.1-py3-none-any.whl"
     "0v26xd98klqxlm8kplasfplb0d5885n887bg48vb0ivhms1n2i1g")
    ("https://files.pythonhosted.org/packages/aa/1f/517eaa0187ba106a9da97160ce2add3a371812681dc440930b267f714e42/opentelemetry_exporter_otlp_proto_http-1.45.1-py3-none-any.whl"
     "00074g8a7vg214rwyaly6f31cdzzabj9d9j4mlpvazrwfprpra94")
    ("https://files.pythonhosted.org/packages/ab/9a/42ec8180a769516ae757e893b69736826efceac7332553915b4528a91c6d/opentelemetry_proto-1.45.1-py3-none-any.whl"
     "0vmla8n4abzsmaawj2bfd8pyqwwn4yxpyqyjsc61hg052f22m3pk")
    ("https://files.pythonhosted.org/packages/95/3c/87c42b4bd6dd297536f04cd9383d212ac557ecd49f2cbdcd46da1c9ef5c8/opentelemetry_sdk-1.45.1-py3-none-any.whl"
     "190c4ln4y0ixqjpl4x1x59vmimabligi32c96h90i099qhfw2166")
    ("https://files.pythonhosted.org/packages/bc/14/67f8aa798857f8cf686f515bf93d9bb877ce952ddc8efae0fa25b45ce0d6/opentelemetry_semantic_conventions-0.66b1-py3-none-any.whl"
     "06sqbra3aaynprsp94hqsgjb2jy5kbf2nppm2d9b742l66sdxkfl")
    ("https://files.pythonhosted.org/packages/63/34/ba1c580383c9eada3711951fef0795c80b829a078d72188184bcab9dd527/packaging-26.3-py3-none-any.whl"
     "076d4fdk71rwap5l9bfh1bx1c3pk1bwjn9p0zm2g94sfiry3y6fp")
    ("https://files.pythonhosted.org/packages/9e/c3/059298687310d527a58bb01f3b1965787ee3b40dce76752eda8b44e9a2c5/pexpect-4.9.0-py2.py3-none-any.whl"
     "08rm4mza8w0f45hd1qd72a9cyapp1bn6qciyvki6p4z4h3hd2dkj")
    ("https://files.pythonhosted.org/packages/c4/72/02445137af02769918a93807b2b7890047c32bfb9f90371cbc12688819eb/protobuf-6.33.6-py3-none-any.whl"
     "00b9pb7nw00074y222xqpvhl5v4i01j6ds4cisznjvj7dh09w5vp")
    ("https://files.pythonhosted.org/packages/22/a6/858897256d0deac81a172289110f31629fc4cee19b6f01283303e18c8db3/ptyprocess-0.7.0-py2.py3-none-any.whl"
     "0dgg5x4nvdpfiz552diy11xg72y14s38hjz9qxygafnfgybg6hab")
    ("https://files.pythonhosted.org/packages/19/1f/3eefd5c84c35cae44549ce1c7f7e58f7945b34f5a6bce07a135438522073/pyasn1-0.6.5-py3-none-any.whl"
     "11v5wshgwl2532c36s0yfv7ijjqsvfgri75kff2nn295w7yb05s0")
    ("https://files.pythonhosted.org/packages/47/8d/d529b5d697919ba8c11ad626e835d4039be708a35b0d22de83a269a6682c/pyasn1_modules-0.4.2-py3-none-any.whl"
     "0jn1w8fmnsxx8c8gvs06753ri3rnfpf0wq66796bccnf0y93l999")
    ("https://files.pythonhosted.org/packages/0c/c3/44f3fbbfa403ea2a7c779186dc20772604442dde72947e7d01069cbe98e3/pycparser-3.0-py3-none-any.whl"
     "14m9c1hjci38clwg0bvvil3ja5sjka1k2ghw9i97ssx3d50l29xp")
    ("https://files.pythonhosted.org/packages/72/b8/b864503789ef5c58597d2a7b4adbee62c26440ab1e682581fc6838df8947/pydantic-2.14.3-py3-none-any.whl"
     "1a6sz3p5wdb4qnlpc9n13vrdk1r7m3inljcqqzs4qzmbh9vk8yrz")
    ("https://files.pythonhosted.org/packages/91/23/e0c6e3cd09a0ac809953fea698c816b9f03bf0b35b6820c9553e4f5d85a8/pydantic_core-2.50.4-cp312-cp312-manylinux2014_x86_64.manylinux_2_17_x86_64.whl"
     "1pbdsg8lyq84hqv0wixr1f5wk8bfbnxb3jnckn8634lxgpi9h7f8")
    ("https://files.pythonhosted.org/packages/77/c1/6e422f34e569cf8e18df68d1939c81c099d2b61e4f7d9621c8a77560799c/pydantic_settings-2.14.2-py3-none-any.whl"
     "0h4lki0nkl3372vp0w6mikjyyz8qsk1bq3x5bq6mbdhhg6rrf352")
    ("https://files.pythonhosted.org/packages/50/ca/44de4e75f8aadc457f0634be3b542815078ded46dca30efb960edeecad6e/pyjwt-2.15.1-py3-none-any.whl"
     "14z1qpp30vn5nv2izyfs0jc53xwv39cgziv4i81a2s3p3xirvma2")
    ("https://files.pythonhosted.org/packages/ec/57/56b9bcc3c9c6a792fcbaf139543cee77261f3651ca9da0c93f5c1221264b/python_dateutil-2.9.0.post0-py2.py3-none-any.whl"
     "09q48zvsbagfa3w87zkd2c5xl54wmb9rf2hlr20j4a5fzxxvrcm8")
    ("https://files.pythonhosted.org/packages/0b/d7/1959b9648791274998a9c3526f6d0ec8fd2233e4d4acce81bbae76b44b2a/python_dotenv-1.2.2-py3-none-any.whl"
     "0ni8rfxr9rk8bn78mak47mg9mdn6wdpsxn4bidd4bpi4k9w190hx")
    ("https://files.pythonhosted.org/packages/e1/04/e8135ebd1ad02c56ec633277529b2602ff99ff634be76cdba5744cf554fd/python_multipart-0.0.32-py3-none-any.whl"
     "08rfzqhjhkn4qr71l6v17j8hx2gwdwlhgqaj9s4qr1qndxvkyvgz")
    ("https://files.pythonhosted.org/packages/8b/9d/b3589d3877982d4f2329302ef98a8026e7f4443c765c46cfecc8858c6b4b/pyyaml-6.0.3-cp312-cp312-manylinux2014_x86_64.manylinux_2_17_x86_64.manylinux_2_28_x86_64.whl"
     "1p7wpshndnmzija51f0ab0k84m7484b58haqfznd5qndgj5c075s")
    ("https://files.pythonhosted.org/packages/2c/58/ca301544e1fa93ed4f80d724bf5b194f6e4b945841c5bfd555878eea9fcb/referencing-0.37.0-py3-none-any.whl"
     "0c92d73yqnl26l1wn7a6dvvlmnaasf8nhwb1jc3cja4nz6ljj4rq")
    ("https://files.pythonhosted.org/packages/a0/f4/c67b0b3f1b9245e8d266f0f112c500d50e5b4e83cb6f3b71b6528104182a/requests-2.34.2-py3-none-any.whl"
     "1q3qw83lj7q63jdr7jxm6y6miczkq034jmg466mwcfpqfb0n039a")
    ("https://files.pythonhosted.org/packages/4d/78/119878110660b2ad709888c8a1614fce7e2fab39080ab960656dc8605bf6/rfc8785-0.1.4-py3-none-any.whl"
     "0j6d3djyqn3wrf4xahdwqm7wvp949aiy2xhwd41hgkwf8h5nj3aj")
    ("https://files.pythonhosted.org/packages/1d/6d/b26eb1e75395925b3a142ed351cbed2ec8212f5c9d937aee3df32c701baa/rpds_py-2026.9.1-cp312-cp312-manylinux_2_17_x86_64.manylinux2014_x86_64.whl"
     "1avy70r2kiwn7b892c5smw9cs8dnp0nsdk8l5wd7rb3dam8xmpmd")
    ("https://files.pythonhosted.org/packages/b7/46/f5af3402b579fd5e11573ce652019a67074317e18c1935cc0b4ba9b35552/secretstorage-3.5.0-py3-none-any.whl"
     "0dw14ikc40q7rr0flmrma8nf1v4f8gjvizf0bcncnpvjq245irhc")
    ("https://files.pythonhosted.org/packages/b2/88/cabf98d017d7b940720e514e5f8ee02e3e6f7495caf93c30735a38387ec4/sentry_sdk-2.73.0-py3-none-any.whl"
     "17nsksqf047d40dw7k1wg9yc5nkss8aban0qb64vpbd5is9adkqb")
    ("https://files.pythonhosted.org/packages/cb/21/4df9fbc0c72b9bca39b5d53eff6813dc1738a1562983e0c614054e9dbb8d/setproctitle-1.3.8-cp312-cp312-manylinux1_x86_64.manylinux_2_28_x86_64.manylinux_2_5_x86_64.whl"
     "1yxbliw0v51188ggkia0f23721qwp8igri17ps038id2h065wxja")
    ("https://files.pythonhosted.org/packages/b7/ce/149a00dd41f10bc29e5921b496af8b574d8413afcd5e30dfa0ed46c2cc5e/six-1.17.0-py2.py3-none-any.whl"
     "0x1jdic712dylbnyiqdj4xyxrlx0gaacynmbmkfiym4hxn8z68a7")
    ("https://files.pythonhosted.org/packages/c1/d4/59e74daffcb57a07668852eeeb6035af9f32cbfd7a1d2511f17d2fe6a738/smmap-5.0.3-py3-none-any.whl"
     "0bvvzj4mvwrz20989afjj0ai9yzc4w16a7lspbv9qi31b9fy01n1")
    ("https://files.pythonhosted.org/packages/37/c3/6eeb6034408dac0fa653d126c9204ade96b819c936e136c5e8a6897eee9c/socksio-1.0.0-py3-none-any.whl"
     "1wxirdfiqxh8imh3rcrayfd613zlrjw78vgh2rxqskmkz4aizp4m")
    ("https://files.pythonhosted.org/packages/4f/18/d24df2f733ee0655c58717d51add4118a70e64692d0e47d403b9aac4cf98/soupsieve-4.0-py3-none-any.whl"
     "182hhlqnv96xxjqnnr14rzjrhgi44b7w5idlrxv6dq4hrszr8x2y")
    ("https://files.pythonhosted.org/packages/ff/07/45c21ed03d708c477367305726b89919b020a3a2a01f72aaf5ad941caf35/sse_starlette-3.4.1-py3-none-any.whl"
     "1l6iddf4gi4rihbaf0d769mchkf9w6ywzc71ls1dax6my4hwyhvb")
    ("https://files.pythonhosted.org/packages/ec/bb/2799cc2ede3ed41131f8975621e7213dfc7ef4acbbaadfa440f32500c370/starlette-1.3.1-py3-none-any.whl"
     "1ihl6yjib9hnjlv1s9ix901pvx62rqkdcyyz89mg5hy326p2ldy7")
    ("https://files.pythonhosted.org/packages/a9/18/489c97b834dfff9cf2fc2507cede4bcd4b11e67f84bc462acd1992496f86/structlog-26.1.0-py3-none-any.whl"
     "07nrscl3863rwqi7hiwgz03spzyq4vgfw96a3qh6sgipdins50g0")
    ("https://files.pythonhosted.org/packages/d6/26/1ff2b0721ac66a3ec5b1402b333110b352ab0a8724052ac279a7b82d40c4/tenacity-9.2.1-py3-none-any.whl"
     "03jqsqm7qrv06dv2vrwb5plpnggfys98pc5bpsvslsr975sz2mly")
    ("https://files.pythonhosted.org/packages/da/46/7d84138a60a8bd796825b2d38ebe92d0d16501ca57d501b7c5d677401bbc/tomlkit-0.15.2-py3-none-any.whl"
     "0dzlf8icyhcy3547mbq5qrxn6k10z6vmyf4p8jwkfc1s2q928mh5")
    ("https://files.pythonhosted.org/packages/8a/2f/6e6781b31677231366cb3cf27bc8269157f6d4b03c9032865a4f5f2bbe7e/tree_sitter-0.26.0-cp312-cp312-manylinux2014_x86_64.manylinux_2_17_x86_64.manylinux_2_28_x86_64.whl"
     "197sxign4sh62xkvz1i6rgpd88r5plcb1ya1yw5bpn4208xk6sss")
    ("https://files.pythonhosted.org/packages/d7/22/9f70bc3d3b942ab9fc0f89c1dc9e087519a3a94f64ae6b7377aae3a7a0f0/tree_sitter_bash-0.25.1-cp310-abi3-manylinux2014_x86_64.manylinux_2_17_x86_64.manylinux_2_28_x86_64.whl"
     "05xi53fmjqsn739cdcqfmknm75ph2rhiwdfahxxdwv3rp15lqj1z")
    ("https://files.pythonhosted.org/packages/19/97/56608b2249fe206a67cd573bc93cd9896e1efb9e98bce9c163bcdc704b88/truststore-0.10.4-py3-none-any.whl"
     "10frc4rvbc4wx1cxnsk6n6r5gavg3za456wmn7ilspxv3k7sxbmd")
    ("https://files.pythonhosted.org/packages/49/d3/b8441a820a491ddfc024b0b0cf0393375b75ea13866d9c66727e54c2fc80/typing_extensions-4.16.0-py3-none-any.whl"
     "1s62f1iqvmshyfrzx76f752pmxpijx7a3bbnn70i7s3l2d4al728")
    ("https://files.pythonhosted.org/packages/de/0c/ea2544850a7c135e15033a5c7a8e7211136184b7ae63e2239d557c2b3019/typing_inspection-0.4.5-py3-none-any.whl"
     "0f8wdcxd4ib2s7vwg10cfv74lspxgnhwgq0552zy2f9b8hsha8dw")
    ("https://files.pythonhosted.org/packages/92/9d/c4e665119135114480843e7ab388fa94d8480650450e6f8e26b70d323a4c/urllib3-2.8.0-py3-none-any.whl"
     "1qy6bb3qdfsy8zclfxnafjwir3rj25gv7pr8ddbsjsnkd3jwmwqc")
    ("https://files.pythonhosted.org/packages/00/23/2b68f9ffa7da1b344140b4f013fc56270e1fe43310da815104e6db886e58/uuid_utils-1.2.0-cp310-abi3-manylinux_2_17_x86_64.manylinux2014_x86_64.whl"
     "11rv85prhcb74pyf9437zxb868w56fdsiglhi4mbx5a28n5x27ha")
    ("https://files.pythonhosted.org/packages/31/a3/5b1562db76a5a488274b2332a97199b32d0442aca0ed193697fd47786316/uvicorn-0.46.0-py3-none-any.whl"
     "0j4hg9433svdwrf8bivvbcsdvgi260i0b1hjrapn5lbjv6zbrsxv")
    ("https://files.pythonhosted.org/packages/8a/cf/e3ad894ed5909a7c44b0707e89bc25d19a3d78b3a7aec846119443b6ae56/watchfiles-1.3.0-cp310-abi3-manylinux_2_17_x86_64.manylinux2014_x86_64.whl"
     "1laclwpvgrmnaz2qvycf75fg3ka7ndnqcb011dampz96wi4qnxmm")
    ("https://files.pythonhosted.org/packages/6f/28/258ebab549c2bf3e64d2b0217b973467394a9cea8c42f70418ca2c5d0d2e/websockets-16.0-py3-none-any.whl"
     "1v6f26h4cpfljjyj86ih29ls8zrcbwhm9vfxfqr87p6iz9idndqn")))

(define (wheel-origin url hash)
  (origin
   (method url-fetch)
   (uri url)
   (file-name (basename url))
   (sha256 (base32 hash))))

(define-public mistral-vibe
  (package
   (name "mistral-vibe")
   (version %mistral-vibe-version)
   (source #f)
   (build-system gnu-build-system)
   (arguments
    (list
     #:tests? #f
     #:modules '((guix build gnu-build-system)
                 (guix build utils)
                 (ice-9 ftw)
                 (srfi srfi-26))
     #:phases
     #~(modify-phases %standard-phases
         (delete 'unpack)
         (delete 'configure)
         (delete 'build)
         (replace 'install
           (lambda _
             ;; pip wants the real wheel file names, without the store hash.
             (mkdir "wheels")
             (for-each (lambda (whl)
                         (copy-file whl (string-append "wheels/"
                                                       (strip-store-file-name whl))))
                       (list #$@(map (cut apply wheel-origin <>)
                                     %mistral-vibe-wheels)))
             (apply invoke "python3" "-m" "pip" "install"
                    "--no-deps" "--no-index" "--no-build-isolation"
                    "--disable-pip-version-check"
                    (string-append "--prefix=" #$output)
                    (find-files "wheels" "\\.whl$"))))
         (add-after 'install 'patch-runpath
           ;; manylinux extensions and the bundled vibe-rs binary expect
           ;; the host loader, libc and libgcc_s.
           (lambda* (#:key inputs #:allow-other-keys)
             (let ((ld (search-input-file inputs "lib/ld-linux-x86-64.so.2"))
                   (rpath (string-append
                           (dirname (search-input-file inputs "lib/libc.so.6"))
                           ":"
                           (dirname (search-input-file inputs "lib/libgcc_s.so.1")))))
               (for-each (cut invoke "patchelf" "--add-rpath" rpath <>)
                         (find-files #$output "\\.so(\\..*)?$"))
               (for-each (lambda (bin)
                           (invoke "patchelf" "--set-interpreter" ld bin)
                           (invoke "patchelf" "--add-rpath" rpath bin))
                         (find-files #$output "^vibe-rs$")))))
         (add-after 'install 'drop-dependency-scripts
           ;; Only expose vibe's own entry points in the profile.
           (lambda _
             (for-each delete-file
                       (find-files (string-append #$output "/bin")
                                   (lambda (file stat)
                                     (not (string-prefix? "vibe"
                                                          (basename file))))))))
         (add-after 'patch-runpath 'wrap
           (lambda _
             (let ((site (string-append #$output "/lib/python"
                                        #$(version-major+minor
                                           (package-version python))
                                        "/site-packages")))
               (for-each (lambda (prog)
                           (wrap-program prog
                             `("GUIX_PYTHONPATH" = (,site))
                             '("PYTHONNOUSERSITE" = ("1"))))
                         (find-files (string-append #$output "/bin")
                                     "^vibe"))))))))
   (native-inputs (list patchelf))
   (inputs (list bash-minimal `(,gcc "lib") glibc python))
   (supported-systems '("x86_64-linux"))
   (home-page "https://github.com/mistralai/mistral-vibe")
   (synopsis "Mistral's command-line coding assistant")
   (description "Mistral Vibe is a command-line coding agent powered by Mistral
models.  It explores and edits the code base and runs commands from natural
language instructions.  This package installs the upstream locked set of PyPI
wheels instead of building each dependency from source.")
   (license license:asl2.0)))
