package core

import (
	"os"
	"path/filepath"
	"testing"

	C "github.com/metacubex/mihomo/constant"
)

func TestAcceptCandidateConfigKeepsAcceptedFileOnRejection(t *testing.T) {
	dir := t.TempDir()
	accepted := filepath.Join(dir, "config.yaml")
	candidate := filepath.Join(dir, "smart-routing-candidate.yaml")
	const previous = "rules: ['MATCH,DIRECT']\n"
	if err := os.WriteFile(accepted, []byte(previous), 0o600); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(candidate, []byte("rules: ['DOMAIN,example.test,missing-exit']\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := acceptCandidateConfig(accepted); err == nil {
		t.Fatal("expected semantic config rejection")
	}
	got, err := os.ReadFile(accepted)
	if err != nil || string(got) != previous {
		t.Fatalf("accepted file changed: %q, %v", got, err)
	}

	const next = "rules: ['MATCH,REJECT']\n"
	if err := os.WriteFile(candidate, []byte(next), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err = acceptCandidateConfig(accepted); err != nil {
		t.Fatal(err)
	}
	got, err = os.ReadFile(accepted)
	if err != nil || string(got) != next {
		t.Fatalf("candidate was not promoted: %q, %v", got, err)
	}
	if _, err := os.Stat(candidate); !os.IsNotExist(err) {
		t.Fatalf("candidate still exists: %v", err)
	}
}

func TestSmartRoutingRulesUseFirstMatchingCategory(t *testing.T) {
	dir := t.TempDir()
	running := filepath.Join(dir, "config.yaml")
	const candidate = `
dns:
  enable: true
  nameserver: [9.9.9.9]
  nameserver-policy:
    '+.example.test': 9.9.9.9
  proxy-server-nameserver: [9.9.9.9]
  proxy-server-nameserver-policy:
    node.kunlun05dns.com: 1.1.1.1
proxies:
  - {name: SmartNode-1, type: socks5, server: node.kunlun05dns.com, port: 1080}
proxy-groups:
  - {name: SmartRegion-JP, type: url-test, proxies: [SmartNode-1], url: 'https://probe.example.test/204', interval: 300, lazy: true, hidden: true, empty-fallback: REJECT}
  - {name: SmartRoute-developer-network, type: select, proxies: [SmartRegion-JP, SmartNode-1]}
  - {name: SmartRoute-ai, type: select, proxies: [SmartNode-1]}
  - {name: SmartRoute-development, type: select, proxies: [SmartNode-1]}
  - {name: SmartRoute-other, type: select, proxies: [SmartNode-1]}
rules:
  - 'DOMAIN,github.com,SmartRoute-developer-network'
  - 'DOMAIN-SUFFIX,github.com,SmartRoute-ai'
  - 'DOMAIN-SUFFIX,chatgpt.com,SmartRoute-ai'
  - 'DOMAIN,ghcr.io,SmartRoute-development'
  - 'DOMAIN-SUFFIX,taobao.com,DIRECT'
  - 'MATCH,SmartRoute-other'
`
	if err := os.WriteFile(filepath.Join(dir, "smart-routing-candidate.yaml"), []byte(candidate), 0o600); err != nil {
		t.Fatal(err)
	}
	cfg, err := acceptCandidateConfig(running)
	if err != nil {
		t.Fatal(err)
	}
	if proxy := cfg.Proxies["SmartRegion-JP"]; proxy == nil || proxy.Type() != C.URLTest {
		t.Fatal("regional exit did not parse as a URL-test group")
	}
	if len(cfg.DNS.ProxyServerPolicy) != 1 || len(cfg.DNS.ProxyServerNameserver) != 1 || len(cfg.DNS.NameServerPolicy) != 1 {
		t.Fatalf("missing DNS policies: %+v", cfg.DNS)
	}
	targets := map[string]string{
		"github.com":      "SmartRoute-developer-network",
		"api.chatgpt.com": "SmartRoute-ai",
		"ghcr.io":         "SmartRoute-development",
		"www.taobao.com":  "DIRECT",
		"other.example":   "SmartRoute-other",
	}
	for host, want := range targets {
		metadata := &C.Metadata{Host: host}
		var target string
		for _, rule := range cfg.Rules {
			if matched, adapter := rule.Match(metadata, C.RuleMatchHelper{}); matched {
				target = adapter
				break
			}
		}
		if target != want {
			t.Errorf("%s routed to %s, want %s", host, target, want)
		}
	}
}
