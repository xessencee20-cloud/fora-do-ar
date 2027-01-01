package main

import (
	"bytes"
	"compress/gzip"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
)

type nuvem map[string][]byte

func (n nuvem) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	if b, ok := n[r.URL.Path[1:]]; ok {
		_, _ = w.Write(b)
		return
	}
	http.NotFound(w, r)
}

func (n nuvem) por(destino, versao, conteudo string) Arquivo {
	var b bytes.Buffer
	z := gzip.NewWriter(&b)
	_, _ = z.Write([]byte(conteudo))
	z.Close()
	nome := destino + "-" + versao + ".gz"
	n[nome] = b.Bytes()
	s := sha256.Sum256([]byte(conteudo))
	return Arquivo{nome, destino, hex.EncodeToString(s[:]), int64(b.Len())}
}

func (n nuvem) lista(v string, a ...Arquivo) { n["lista.json"], _ = json.Marshal(Lista{v, a}) }

func preparar(t *testing.T) (string, nuvem, string) {
	d, n := t.TempDir(), nuvem{}
	s := httptest.NewServer(n)
	t.Cleanup(s.Close)
	por := func(nome, c string) { _ = os.WriteFile(filepath.Join(d, nome), []byte(c), 0o644) }
	por("versao.json", `{"versao":"0.2.9"}`)
	por("ForaDoAr.exe", "motor")
	por("ForaDoAr.pck", "jogo antigo")
	return d, n, s.URL + "/"
}

func le(d, n string) string { b, _ := os.ReadFile(filepath.Join(d, n)); return string(b) }

func TestAtualizaSoOQueMudou(t *testing.T) {
	d, n, u := preparar(t)
	a, b := n.por("ForaDoAr.exe", "0.2.10", "motor"), n.por("ForaDoAr.pck", "0.2.10", "jogo novo")
	delete(n, a.Baixar) // igual ao instalado: nem pode tentar baixar
	n.lista("0.2.10", a, b)
	ult := 0.0
	v, err := atualizar(d, u, func(x float64, _ string) { ult = x })
	if err != nil || v != "0.2.10" || le(d, "ForaDoAr.pck") != "jogo novo" || ult != 1 {
		t.Fatal(v, err, le(d, "ForaDoAr.pck"), ult)
	}
	if v, err = atualizar(d, u, nil); err != nil || v != "" {
		t.Fatal("não devia atualizar de novo", v, err)
	}
}

func TestArquivoEstragadoNaoMexeEmNada(t *testing.T) {
	d, n, u := preparar(t)
	a, b := n.por("ForaDoAr.exe", "1.0.0", "motor 2"), n.por("ForaDoAr.pck", "1.0.0", "jogo novo")
	n[b.Baixar] = n.por("x", "x", "outra coisa").bytes(n)
	n.lista("1.0.0", a, b)
	if _, err := atualizar(d, u, nil); err == nil {
		t.Fatal("aceitou arquivo adulterado")
	}
	if le(d, "ForaDoAr.exe") != "motor" || le(d, "ForaDoAr.pck") != "jogo antigo" || le(d, "versao.json") != `{"versao":"0.2.9"}` {
		t.Fatal("mexeu na instalação")
	}
	if le(d, "ForaDoAr.exe.novo") != "" {
		t.Fatal("deixou sobra")
	}
}

func (a Arquivo) bytes(n nuvem) []byte { return n[a.Baixar] }

func TestRecusaCaminhoDeFora(t *testing.T) {
	d, n, u := preparar(t)
	for _, ruim := range []string{"../fora.exe", `..\fora.exe`, `C:\x.exe`, "sub/ForaDoAr.exe", "outro.exe", ""} {
		a := n.por("ForaDoAr.pck", "1.0.0", "x")
		a.Destino = ruim
		n.lista("1.0.0", a)
		if _, err := atualizar(d, u, nil); err == nil {
			t.Fatalf("aceitou %q", ruim)
		}
	}
	a := n.por("ForaDoAr.pck", "1.0.0", "x")
	a.Baixar = "../../outro/repo/main/x"
	n.lista("1.0.0", a)
	if _, err := atualizar(d, u, nil); err == nil {
		t.Fatal("aceitou baixar de outro lugar")
	}
}

func TestSemInternetOuVersaoVelha(t *testing.T) {
	d, n, u := preparar(t)
	if v, err := atualizar(d, "http://127.0.0.1:1/", nil); err == nil || v != "" {
		t.Fatal("devia avisar que não conseguiu")
	}
	n.lista("0.2.8", n.por("ForaDoAr.pck", "0.2.8", "mais velho"))
	if v, err := atualizar(d, u, nil); err != nil || v != "" || le(d, "ForaDoAr.pck") != "jogo antigo" {
		t.Fatal("voltou para versão antiga")
	}
}
