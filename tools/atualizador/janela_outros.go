//go:build !windows

package main

import "fmt"

func avisoErro(s string) { fmt.Println("ERRO:", s) }
func umPorVez() bool     { return true }

func comJanela(_ string, f func(func(float64, string))) {
	f(func(float64, string) {})
}
