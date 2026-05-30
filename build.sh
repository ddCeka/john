#!/bin/bash

prepare() {
  patch -Np1 < "patches/configure.ac.patch"
  patch -Np1 < "patches/john.conf-poorman.patch"
  # Fix python3 compatibility https://github.com/openwall/john/issues/4564
  patch -Np1 < "patches/ssh2john-python3-compat.patch"
  cd src
  autoreconf -fiv
}

build() {
  local options=(
    --prefix=$HOME
    --with-systemwide
    --disable-native-tests
    --enable-openmp
    --enable-opencl
    --enable-pkg-config
    --enable-pcap
  )

  ./configure "${options[@]}"
  make -s clean; make LDFLAGS+=-s -sj8
}

package() {
  cd ..
  mkdir -p "$HOME/.local/share/john"

  # config
  install -Dm 600 run/john.conf -t "$HOME/.local/share/john"
  install -Dm 600 run/*.conf -t "$HOME/.local/share/john"

  # bip-0039 wordlist
  install -Dm 600 run/bip-0039/* -t "$HOME/.local/share/john/bip-0039"

  # chrome indexed db
  install -Dm 600 run/ccl_chrome_indexeddb/* -t "$HOME/.local/share/john/ccl_chrome_indexeddb"

  # dns
  install -Dm 600 run/dns/* -t "$HOME/.local/share/john/dns"

  # opencl kernel
  install -Dm 600 run/opencl/* -t "$HOME/.local/share/john/opencl"
  install -Dm 600 run/opencl/blake2_mjosref/* -t "$HOME/.local/share/john/opencl/blake2_mjosref"
  install -Dm 600 run/opencl/ed25519-donna/* -t "$HOME/.local/share/john/opencl/ed25519-donna"

  # docs
  install -d "$HOME/.local/share/john/doc"
  cp -r doc/* "$HOME/.local/share/john/doc"
  rm "$HOME/.local/share/john/doc/README"
  install -Dm 600 README.md "$HOME/.local/share/john/doc"
  install -Dm 600 doc/LICENSE -t "$HOME/.local/share/john/doc"
  chmod 600 "$HOME"/.local/share/john/doc/*

  # completions
  install -Dm 600 run/john.bash_completion "$HOME/.config/bash/bash-completion/john"
  install -Dm 600 run/john.zsh_completion "$HOME/.config/zsh/site-functions/_john"

  # scripts
  install -d "$$HOME/.local/bin" "$HOME/.local/lib/john"
  install -Dm 700 run/{*.py,*.pl,*.rb,*.lua,*.js,mailer,benchmark-unify} -t "$HOME/.local/lib/john"
  for ext in lua pl rb py; do
    for script in run/*."${ext}"; do
      ln -sf "$HOME/.local/lib/john/$(basename "${script}")" "$HOME/.local/bin/$(basename "${script/.${ext}/}")"
    done
  done
  install -Dm 600 run/*.pm run/lib/* -t "$HOME/.local/lib/john/lib"

  # binaries
  install -Dm 700 run/john -t "$HOME/.local/bin"
  local john_bins=(bitlocker2john calc_stat cprepair dmg2john eapmd5tojohn genmkvpwd hccap2john \
                   keepass2john mkvcalcproba putty2john racf2john raw2dyna SIPdump tgtsnarf \
                   uaf2john vncpcap2john wpapcap2john)
  for bin in "${john_bins[@]}"; do
    install -Dm 700 "run/${bin}" -t "$HOME/.local/lib/john"
    ln -sf "$HOME/.local/lib/john/${bin}" "$HOME/.local/bin/${bin}"
  done

  # symlink john
  for link in $(find run -maxdepth 1 -type l); do
    ln -s john "$HOME/.local/bin/$(basename "${link}")"
    ln -s "$HOME/.local/bin/john" "$HOME/.local/lib/john/$(basename "${link}")"
  done

  # data
  install -Dm 600 run/*.chr run/*.lst run/*.pm run/dictionary* run/stats -t "$HOME/.local/share/john"
  install -Dm 600 run/rules/* -t "$HOME/.local/share/john/rules"
}

prepare
build
package

# vim: ts=2 sw=2 et:
