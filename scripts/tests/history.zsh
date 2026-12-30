#!/usr/bin/env zsh
# Which commands .zshrc keeps out of the history file (all keys are made up)
cd ${0:A:h:h:h}
source <(sed -n '/^function _keep_secrets_out/,/^}/p' .zshrc)
(( $+functions[_keep_secrets_out] )) || { print "  FAIL  _keep_secrets_out is not in .zshrc"; exit 1 }
integer failed=0
check() { # <kept out: 2, saved: 0> <command>
  _keep_secrets_out "$2"$'\n'
  local got=$?
  if (( got == $1 )); then print -r "  pass  $2"; else print -r "  FAIL  $2 ($got instead of $1)"; failed=1; fi
}
x=0123456789abcdefABCDEF
check 2 "export ANTHROPIC_AUTH_TOKEN=whatever-$x"
check 2 "export OPENAI_API_KEY=\"abc$x\""
check 2 "API_KEY='abc$x' python run.py"
check 2 "cd x && DB_PASSWORD=hunter22 ./start"
check 2 "env my_secret=abcdefgh make"
check 2 "curl -H 'Authorization: Bearer abc$x' https://example.com"
check 2 "curl -H \"x-api-key: sk-ant-api03-$x\" https://example.com"
check 2 "git clone https://ghp_$x@github.com/a/b"
check 2 "huggingface-cli login --token hf_$x"
check 2 "aws configure set aws_access_key_id AKIAABCDEFGHIJKLMNOP"
check 2 "mysql --password=hunter22 db"
check 0 'export OPENAI_API_KEY=$(pass openai)'
check 0 'export OPENAI_API_KEY="$OTHER"'
check 0 'export TOKEN=`cat file`'
check 0 'curl -H "Authorization: Bearer $TOKEN" https://example.com'
check 0 'unset API_KEY; export API_KEY='
check 0 'git commit -m "add token refresh, key=value parsing"'
check 0 'rg "password" src'
check 0 'ls ~/disk-usage/task-force-one-two-three-four'
check 0 'cd ~/projects/risk-assessment-tool-for-everyone'
check 0 'yabai -m rule --add label="key" app="^KeyCastr$"'
check 0 'curl -H "Authorization: Bearer <your key>" https://example.com'
check 0 'export HF_TOKEN=<token>'
check 0 'nvim .env'
check 0 'sort --key=2 file'
check 0 'jq ".token" a.json'
(( failed )) && exit 1
print "history: commands with keys in them are not saved"
