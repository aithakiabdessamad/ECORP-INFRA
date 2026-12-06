# Verifie chaque mot de passe des qu'il est tape (OK / FAUX) et redemande si FAUX.
ldap_ok(){ [ -n "$2" ] || return 1
  docker exec -e LDAPTLS_REQCERT=never -e LU="$1" -e LP="$2" "$(docker ps -q -f name=ecorp_orangehrm.1)" php -r '$c=ldap_connect("ldaps://10.2.0.11:636");ldap_set_option($c,LDAP_OPT_PROTOCOL_VERSION,3);ldap_set_option($c,LDAP_OPT_REFERRALS,0);exit(@ldap_bind($c,getenv("LU"),getenv("LP"))?0:1);'; }
hrm_ok(){ local tok r j="$T/chk"; rm -f "$j"
  tok=$(curl -s -c "$j" -b "$j" "$HRM/auth/login" | grep -o 'token="&quot;[^&]*' | head -1 | sed 's/.*&quot;//')
  r=$(curl -s -o /dev/null -w '%{redirect_url}' -c "$j" -b "$j" --data-urlencode "_token=$tok" --data-urlencode "username=admin" --data-urlencode "password=$1" "$HRM/auth/validate")
  case "$r" in *auth/login*|"") return 1;; *) return 0;; esac; }
readpw(){ local p
  while true; do
    read -rsp "$1" p; echo >&2
    case "$1" in
      *svc-ldap*) ldap_ok svc-ldap@ecorp.local "$p";;
      *test.sso*) ldap_ok test.sso@ecorp.local "$p";;
      *) hrm_ok "$p";;
    esac
    if [ $? -eq 0 ]; then echo "   -> OK" >&2; printf '%s' "$p"; return; fi
    echo "   -> FAUX, recommence (attention a Verr. Maj)" >&2
  done; }
