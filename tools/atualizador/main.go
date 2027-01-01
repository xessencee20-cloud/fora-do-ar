// Atualizador do Fora do Ar: o atalho abre este programa, que confere se há versão nova no GitHub,
// baixa o que mudou, confere e abre o jogo. Sem internet, abre a versão que já está instalada.
//
// Segurança: só fala com o repositório gravado aqui dentro, por HTTPS; cada arquivo tem que bater
// com o SHA-256 da lista; nada é gravado fora da pasta do jogo; e a troca só acontece depois que
// todos os arquivos chegaram inteiros.
package main

import (
	"compress/gzip"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"
)

const (
	enderecoPadrao = "https://raw.githubusercontent.com/xessencee20-cloud/fora-do-ar/updates/"
	jogo           = "ForaDoAr.exe"
	tetoArquivo    = 600 << 20
)

type Arquivo struct {
	Baixar  string `json:"baixar"`           // nome no GitHub, sempre com a versão, compactado em gzip
	Destino string `json:"destino"`          // onde fica na pasta do jogo
	SHA256  string `json:"sha256"`           // do arquivo já descompactado
	Tamanho int64  `json:"tamanho"`          // do arquivo que viaja pela rede
	Partes  int    `json:"partes,omitempty"` // dividido em nome.0, nome.1... quando passa do limite do GitHub
}

type Lista struct {
	Versao   string    `json:"versao"`
	Arquivos []Arquivo `json:"arquivos"`
}

type versaoLocal struct {
	Versao string `json:"versao"`
}

// Só nomes simples: nada de pastas, "..", letra de unidade ou caminho de rede
var nomeOK = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9._-]{0,80}$`)

// Programas que a atualização pode trocar
var destinos = map[string]bool{"ForaDoAr.exe": true, "ForaDoAr.pck": true, "Atualizador.exe": true}

func maisNova(a, b string) bool {
	x, y := strings.Split(a, "."), strings.Split(b, ".")
	for i := 0; i < len(x) || i < len(y); i++ {
		var p, q int
		if i < len(x) {
			p, _ = strconv.Atoi(x[i])
		}
		if i < len(y) {
			q, _ = strconv.Atoi(y[i])
		}
		if p != q {
			return p > q
		}
	}
	return false
}

func soma(caminho string) string {
	f, err := os.Open(caminho)
	if err != nil {
		return ""
	}
	defer f.Close()
	h := sha256.New()
	if _, err := io.Copy(h, f); err != nil {
		return ""
	}
	return hex.EncodeToString(h.Sum(nil))
}

func buscar(c *http.Client, url string) (*http.Response, error) {
	r, err := c.Get(url)
	if err != nil {
		return nil, err
	}
	if r.StatusCode != http.StatusOK {
		r.Body.Close()
		return nil, fmt.Errorf("%s respondeu %d", url, r.StatusCode)
	}
	return r, nil
}

func (l Lista) valida() error {
	if !regexp.MustCompile(`^\d{1,4}\.\d{1,4}\.\d{1,4}$`).MatchString(l.Versao) || len(l.Arquivos) == 0 || len(l.Arquivos) > 10 {
		return errors.New("lista de atualização inválida")
	}
	for _, a := range l.Arquivos {
		if !nomeOK.MatchString(a.Baixar) || !destinos[a.Destino] || len(a.SHA256) != 64 || a.Partes < 0 || a.Partes > 40 {
			return fmt.Errorf("arquivo inesperado na lista: %q", a.Destino)
		}
	}
	return nil
}

type conta struct {
	r     io.Reader
	feito *int64
	aviso func()
}

func (c conta) Read(p []byte) (int, error) {
	n, err := c.r.Read(p)
	*c.feito += int64(n)
	c.aviso()
	return n, err
}

// atualizar devolve a versão nova instalada, ou "" se não havia nada a fazer.
// progresso recebe de 0 a 1 e a versão que está chegando; pode ser nil.
func atualizar(pasta, base string, progresso func(float64, string)) (string, error) {
	local := versaoLocal{Versao: "0.0.0"}
	if b, err := os.ReadFile(filepath.Join(pasta, "versao.json")); err == nil {
		_ = json.Unmarshal(b, &local)
	}
	r, err := buscar(&http.Client{Timeout: 7 * time.Second}, base+"lista.json")
	if err != nil {
		return "", err
	}
	var lista Lista
	err = json.NewDecoder(io.LimitReader(r.Body, 64<<10)).Decode(&lista)
	r.Body.Close()
	if err != nil {
		return "", err
	}
	if err := lista.valida(); err != nil {
		return "", err
	}
	if !maisNova(lista.Versao, local.Versao) {
		return "", nil
	}

	var falta []Arquivo
	var total, feito int64
	for _, a := range lista.Arquivos {
		if !strings.EqualFold(soma(filepath.Join(pasta, a.Destino)), a.SHA256) {
			falta = append(falta, a)
			total += a.Tamanho
		}
	}
	avisa := func() {
		if progresso != nil && total > 0 {
			progresso(min(1, float64(feito)/float64(total)), lista.Versao)
		}
	}
	avisa()
	novo := func(a Arquivo) string { return filepath.Join(pasta, a.Destino+".novo") }
	limpa := func() {
		for _, a := range falta {
			_ = os.Remove(novo(a))
		}
	}

	// 1. Baixa e confere tudo antes de mexer em qualquer arquivo do jogo
	longo := &http.Client{Timeout: 30 * time.Minute}
	for _, a := range falta {
		if err := baixar(longo, base+a.Baixar, a.Partes, novo(a), a.SHA256, &feito, avisa); err != nil {
			limpa()
			return "", err
		}
	}
	// 2. Troca. Se uma falhar, desfaz as que já foram
	var trocados []string
	for _, a := range falta {
		d := filepath.Join(pasta, a.Destino)
		_ = os.Remove(d + ".velho")
		err := os.Rename(d, d+".velho")
		if err == nil || os.IsNotExist(err) {
			if err = os.Rename(novo(a), d); err != nil {
				_ = os.Rename(d+".velho", d)
			}
		}
		if err != nil {
			for _, t := range trocados {
				_ = os.Remove(t)
				_ = os.Rename(t+".velho", t)
			}
			limpa()
			return "", fmt.Errorf("não deu para trocar %s (o jogo está aberto?): %w", a.Destino, err)
		}
		trocados = append(trocados, d)
	}
	b, _ := json.Marshal(versaoLocal{Versao: lista.Versao})
	if err := os.WriteFile(filepath.Join(pasta, "versao.json"), b, 0o644); err != nil {
		return "", err
	}
	varrer(pasta)
	return lista.Versao, nil
}

// emPartes lê nome.0, nome.1... como se fossem um arquivo só, abrindo um de cada vez
type emPartes struct {
	c     *http.Client
	url   string
	total int
	i     int
	atual io.ReadCloser
}

func (e *emPartes) Read(p []byte) (int, error) {
	for {
		if e.atual == nil {
			if e.i >= e.total {
				return 0, io.EOF
			}
			r, err := buscar(e.c, fmt.Sprintf("%s.%d", e.url, e.i))
			if err != nil {
				return 0, err
			}
			e.atual = r.Body
			e.i++
		}
		n, err := e.atual.Read(p)
		if err == io.EOF {
			e.atual.Close()
			e.atual = nil
			err = nil
		}
		if n > 0 || err != nil {
			return n, err
		}
	}
}

func baixar(c *http.Client, url string, partes int, destino, sha string, feito *int64, aviso func()) error {
	var corpo io.Reader
	if partes > 0 {
		e := &emPartes{c: c, url: url, total: partes}
		defer func() {
			if e.atual != nil {
				e.atual.Close()
			}
		}()
		corpo = e
	} else {
		r, err := buscar(c, url)
		if err != nil {
			return err
		}
		defer r.Body.Close()
		corpo = r.Body
	}
	z, err := gzip.NewReader(conta{corpo, feito, aviso})
	if err != nil {
		return err
	}
	f, err := os.Create(destino)
	if err != nil {
		return err
	}
	h := sha256.New()
	n, err := io.Copy(io.MultiWriter(f, h), io.LimitReader(z, tetoArquivo+1))
	if e := f.Close(); err == nil {
		err = e
	}
	if err == nil && n > tetoArquivo {
		err = errors.New("arquivo grande demais")
	}
	if got := hex.EncodeToString(h.Sum(nil)); err == nil && !strings.EqualFold(got, sha) {
		err = fmt.Errorf("%s chegou diferente do esperado", filepath.Base(destino))
	}
	if err != nil {
		_ = os.Remove(destino)
	}
	return err
}

// varrer apaga as sobras da última troca. O próprio atualizador antigo só some na vez seguinte.
func varrer(pasta string) {
	for d := range destinos {
		_ = os.Remove(filepath.Join(pasta, d+".velho"))
		_ = os.Remove(filepath.Join(pasta, d+".novo"))
	}
}

func main() {
	exe, err := os.Executable()
	if err != nil {
		avisoErro("Não achei a pasta do jogo.")
		return
	}
	pasta := filepath.Dir(exe)
	registro := filepath.Join(pasta, "atualizador.log")
	if !umPorVez() {
		return // clicou duas vezes no atalho
	}
	varrer(pasta)
	base := enderecoPadrao
	if b, err := os.ReadFile(filepath.Join(pasta, "endereco-de-teste.txt")); err == nil {
		// Só para os testes, e só vale para o próprio computador
		if s := strings.TrimSpace(string(b)); strings.HasPrefix(s, "http://127.0.0.1:") {
			base = s
		}
	}
	var nova string
	comJanela(filepath.Join(pasta, "fora_do_ar.ico"), func(p func(float64, string)) {
		nova, err = atualizar(pasta, base, p)
	})
	linha := time.Now().Format("2006-01-02 15:04:05 ")
	switch {
	case err != nil:
		linha += "sem atualizar: " + err.Error()
	case nova != "":
		linha += "atualizado para " + nova
	default:
		linha += "já está na versão mais nova"
	}
	_ = os.WriteFile(registro, []byte(linha+"\r\n"), 0o644)

	if _, e := os.Stat(filepath.Join(pasta, jogo)); os.IsNotExist(e) {
		m := "Não consegui baixar o jogo. Confira a internet e abra de novo pelo atalho."
		if err != nil {
			m += "\n\n" + err.Error()
		}
		avisoErro(m)
		return
	}
	c := exec.Command(filepath.Join(pasta, jogo), os.Args[1:]...)
	c.Dir = pasta
	if err := c.Start(); err != nil {
		avisoErro("Não consegui abrir o jogo. Instale de novo.\n\n" + err.Error())
	}
}
