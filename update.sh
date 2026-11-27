#! /bin/sh

set -eu

b=45

if [ -f container.yaml ]; then mv container.yaml{,.orig}; fi

cat > container.yaml <<_EOF
flatpak:
    id: org.videolan.vlc.Plugin.rpmfusion
    build-extension: true
    runtime: org.fedoraproject.KDE6Platform
    runtime-version: f${b}
    sdk: org.fedoraproject.KDE6Sdk
    name: vlc-plugins-freeworld
    component: vlc-plugins-freeworld-flatpak
    branch: f${b}
    tags: [proprietary]
    packages:
    # for cleanup-commands (part of runtime)
    - coreutils-single
    extra-data:
_EOF

ALL_BUILDS=(
    free::vlc-plugins-freeworld:3.0.24-1
)

X86_64_BUILDS=(
)

for arch in aarch64 ppc64le x86_64; do
    case ${arch} in
    x86_64) ARCH_BUILDS=(${X86_64_BUILDS[*]}) ;;
    *) ARCH_BUILDS= ;;
    esac
    for repo_nvr in ${ALL_BUILDS[*]} ${ARCH_BUILDS[*]} ; do
        repo=${repo_nvr%::*}
        nvr=${repo_nvr#*::}
        p=${nvr%:*}
        vr=${nvr#*:}
        case ${repo} in
            free) url=https://download1.rpmfusion.org/free/fedora/releases/${b}/Everything/${arch}/os/Packages/${p:0:1}/${p}-${vr}.fc${b}.${arch}.rpm ;;
            free/branched) url=https://download1.rpmfusion.org/free/fedora/development/${b}/Everything/${arch}/os/Packages/${p:0:1}/${p}-${vr}.fc${b}.${arch}.rpm ;;
            free/rawhide) url=https://download1.rpmfusion.org/free/fedora/development/rawhide/Everything/${arch}/os/Packages/${p:0:1}/${p}-${vr}.fc${b}.${arch}.rpm ;;
            free/updates) url=https://download1.rpmfusion.org/free/fedora/updates/${b}/${arch}/${p:0:1}/${p}-${vr}.fc${b}.${arch}.rpm ;;
            free/tainted) url=https://download1.rpmfusion.org/free/fedora/tainted/${b}/${arch}/${p:0:1}/${p}-${vr}.fc${b}.${arch}.rpm ;;
            nonfree) url=https://download1.rpmfusion.org/nonfree/fedora/releases/${b}/Everything/${arch}/os/Packages/${p:0:1}/${p}-${vr}.fc${b}.${arch}.rpm ;;
            nonfree/branched) url=https://download1.rpmfusion.org/nonfree/fedora/development/${b}/Everything/${arch}/os/Packages/${p:0:1}/${p}-${vr}.fc${b}.${arch}.rpm ;;
            nonfree/rawhide) url=https://download1.rpmfusion.org/nonfree/fedora/development/rawhide/Everything/${arch}/os/Packages/${p:0:1}/${p}-${vr}.fc${b}.${arch}.rpm ;;
            nonfree/updates) url=https://download1.rpmfusion.org/nonfree/fedora/updates/${b}/${arch}/${p:0:1}/${p}-${vr}.fc${b}.${arch}.rpm ;;
        esac
        f=${url##*/}
        [ -f ${f} ] || curl -LO ${url}
        sha256=$(sha256sum $f | awk '{print $1}')
        size=$(du -b $f | awk '{print $1}')

cat >> container.yaml <<_EOF
        - filename: ${f}
          url: ${url}
          sha256: ${sha256}
          size: ${size}
          only-arches:
              - ${arch}
_EOF
    done
done

cat >> container.yaml <<_EOF
    cleanup-commands: |
        mkdir -p /app/bin /app/share
        ln -sf extra /app/plugins
        echo -e "#!/bin/sh\nfor f in *.rpm; do bsdtar --strip-components=6 -xf \\\$f ./usr/lib64/vlc/; done && rm -fr *.rpm" > /app/bin/apply_extra
        chmod +x /app/bin/apply_extra
_EOF

flatpak-module build-container-local --install
