#!/bin/bash

# Scripts de configuração do Unattended Upgrades

# Adiciona uma origem em Unattended-Upgrade::Allowed-Origins.
#
# Uso (aspas simples, para o shell não expandir ${distro_...}):
#   add_origin_unattended_upgrades '${distro_id}:${distro_codename}-updates'
#   add_origin_unattended_upgrades 'LP-PPA-canonical-server-server-backports:${distro_codename}'

add_origin_unattended_upgrades() {
    local fonte="${1:-}"
    local arquivo="${UU_CONFIG:-/etc/apt/apt.conf.d/50unattended-upgrades}"
    local formato='^[^":;[:cntrl:]]+:[^":;[:space:]]+$'
    local tmp backup status=0

    if [[ ! $fonte =~ $formato ]]; then
        echo "Erro: informe a fonte no formato 'origem:suite'." >&2
        return 1
    fi
    if [[ ! -f $arquivo ]]; then
        echo "Erro: $arquivo não encontrado." >&2
        return 1
    fi
    if [[ ! -w $arquivo ]]; then
        echo "Erro: sem permissão de escrita em $arquivo (use sudo)." >&2
        return 1
    fi

    tmp=$(mktemp) || return 1

    # Insere a fonte antes do "};" que fecha o bloco Allowed-Origins
    FONTE="$fonte" awk '
        /^[[:space:]]*Unattended-Upgrade::Allowed-Origins[[:space:]]*[{]/ { bloco = 1 }
        bloco {
            linha = $0
            sub(/^[[:space:]]+/, "", linha)
            if (index(linha, "\"" ENVIRON["FONTE"] "\";") == 1) existe = 1
            if (linha ~ /^[}];/) {
                if (!existe) { print "    \"" ENVIRON["FONTE"] "\";"; inserido = 1 }
                bloco = 0
            }
        }
        { print }
        END {
            if (existe) exit 10
            if (!inserido) exit 11
        }
    ' "$arquivo" > "$tmp" || status=$?

    case $status in
        0)
            backup="$arquivo.$(date +%Y%m%d-%H%M%S-%N).bak"
            # cat preserva o dono e as permissões do arquivo original
            if cp -p -- "$arquivo" "$backup" && cat -- "$tmp" > "$arquivo"; then
                echo "Fonte '$fonte' adicionada. Backup: $backup"
            else
                echo "Erro: falha ao gravar $arquivo." >&2
                status=1
            fi
            ;;
        10)
            echo "A fonte '$fonte' já está habilitada. Nada a fazer."
            status=0
            ;;
        11)
            echo "Erro: bloco Allowed-Origins não encontrado ou incompleto." >&2
            status=1
            ;;
        *)
            echo "Erro: falha ao processar $arquivo." >&2
            ;;
    esac

    rm -f -- "$tmp"
    return "$status"
}