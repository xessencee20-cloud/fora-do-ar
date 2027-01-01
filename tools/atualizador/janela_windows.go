//go:build windows

package main

import (
	"fmt"
	"runtime"
	"sync/atomic"
	"syscall"
	"unsafe"
)

// Janela pequena com a barra de progresso. Só aparece quando há o que baixar.

var (
	u32 = syscall.NewLazyDLL("user32.dll")
	g32 = syscall.NewLazyDLL("gdi32.dll")
	k32 = syscall.NewLazyDLL("kernel32.dll")

	pMessageBox       = u32.NewProc("MessageBoxW")
	pRegisterClass    = u32.NewProc("RegisterClassExW")
	pCreateWindow     = u32.NewProc("CreateWindowExW")
	pDefWindowProc    = u32.NewProc("DefWindowProcW")
	pShowWindow       = u32.NewProc("ShowWindow")
	pSetForeground    = u32.NewProc("SetForegroundWindow")
	pGetMessage       = u32.NewProc("GetMessageW")
	pTranslateMessage = u32.NewProc("TranslateMessage")
	pDispatchMessage  = u32.NewProc("DispatchMessageW")
	pPostMessage      = u32.NewProc("PostMessageW")
	pPostQuit         = u32.NewProc("PostQuitMessage")
	pDestroyWindow    = u32.NewProc("DestroyWindow")
	pBeginPaint       = u32.NewProc("BeginPaint")
	pEndPaint         = u32.NewProc("EndPaint")
	pInvalidate       = u32.NewProc("InvalidateRect")
	pFillRect         = u32.NewProc("FillRect")
	pDrawText         = u32.NewProc("DrawTextW")
	pLoadImage        = u32.NewProc("LoadImageW")
	pLoadCursor       = u32.NewProc("LoadCursorW")
	pMetrics          = u32.NewProc("GetSystemMetrics")
	pDPIAware         = u32.NewProc("SetProcessDPIAware")
	pSetTimer         = u32.NewProc("SetTimer")
	pBrush            = g32.NewProc("CreateSolidBrush")
	pDeleteObject     = g32.NewProc("DeleteObject")
	pFont             = g32.NewProc("CreateFontW")
	pSelect           = g32.NewProc("SelectObject")
	pTextColor        = g32.NewProc("SetTextColor")
	pBkMode           = g32.NewProc("SetBkMode")
	pMutex            = k32.NewProc("CreateMutexW")
	pModule           = k32.NewProc("GetModuleHandleW")
)

const (
	larg, alt  = 460, 150
	wmFim      = 0x0400 + 1
	wmMostra   = 0x0400 + 2
	corFundo   = 0x00221611 // BGR
	corBarra   = 0x002EC6FF
	corTrilho  = 0x00403530
	corTexto   = 0x00E4EFF4
	corApagado = 0x00A89C94
)

type ret struct{ e, t, d, b int32 }
type pintura struct {
	hdc     uintptr
	erase   int32
	rc      ret
	resto   [2]int32
	reserva [32]byte
}
type classe struct {
	tam, estilo        uint32
	proc               uintptr
	extraC, extraW     int32
	inst, icone, curso uintptr
	fundo              uintptr
	menu, nome         *uint16
	iconeP             uintptr
}
type mensagem struct {
	hwnd   uintptr
	msg    uint32
	w, l   uintptr
	tempo  uint32
	px, py int32
	priv   uint32
}

var (
	pct    atomic.Int64 // 0 a 1000
	versao atomic.Value
)

func u16(s string) *uint16 { p, _ := syscall.UTF16PtrFromString(s); return p }

func avisoErro(s string) {
	pMessageBox.Call(0, uintptr(unsafe.Pointer(u16(s))), uintptr(unsafe.Pointer(u16("Fora do Ar"))), 0x10030)
}

func umPorVez() bool {
	_, _, e := pMutex.Call(0, 0, uintptr(unsafe.Pointer(u16("ForaDoArAtualizador"))))
	return e != syscall.Errno(183)
}

func faixa(hdc uintptr, r ret, cor uintptr) {
	b, _, _ := pBrush.Call(cor)
	pFillRect.Call(hdc, uintptr(unsafe.Pointer(&r)), b)
	pDeleteObject.Call(b)
}

func escreve(hdc uintptr, s string, r ret, tam, peso int, cor, modo uintptr) {
	f, _, _ := pFont.Call(uintptr(-tam), 0, 0, 0, uintptr(peso), 0, 0, 0, 1, 0, 0, 5, 0, uintptr(unsafe.Pointer(u16("Segoe UI"))))
	velha, _, _ := pSelect.Call(hdc, f)
	pTextColor.Call(hdc, cor)
	pBkMode.Call(hdc, 1)
	t := syscall.StringToUTF16(s)
	pDrawText.Call(hdc, uintptr(unsafe.Pointer(&t[0])), uintptr(len(t)-1), uintptr(unsafe.Pointer(&r)), modo|0x20)
	pSelect.Call(hdc, velha)
	pDeleteObject.Call(f)
}

func proc(h uintptr, m uint32, w, l uintptr) uintptr {
	switch m {
	case 0x000F: // WM_PAINT
		var p pintura
		hdc, _, _ := pBeginPaint.Call(h, uintptr(unsafe.Pointer(&p)))
		v, _ := versao.Load().(string)
		n := pct.Load()
		escreve(hdc, "FORA DO AR", ret{28, 20, larg - 28, 52}, 24, 900, corTexto, 0)
		escreve(hdc, "Baixando a versão "+v, ret{28, 58, larg - 28, 82}, 16, 400, corApagado, 0)
		escreve(hdc, fmt.Sprintf("%d%%", n/10), ret{28, 58, larg - 28, 82}, 16, 700, corTexto, 2)
		faixa(hdc, ret{28, 96, larg - 28, 108}, corTrilho)
		faixa(hdc, ret{28, 96, 28 + int32(int64(larg-56)*n/1000), 108}, corBarra)
		pEndPaint.Call(h, uintptr(unsafe.Pointer(&p)))
		return 0
	case 0x0113: // WM_TIMER
		r := ret{larg - 120, 54, larg, 112}
		pInvalidate.Call(h, uintptr(unsafe.Pointer(&r)), 1)
		r = ret{28, 96, larg - 28, 108}
		pInvalidate.Call(h, uintptr(unsafe.Pointer(&r)), 0)
		return 0
	case wmMostra:
		pShowWindow.Call(h, 5)
		pSetForeground.Call(h)
		pSetTimer.Call(h, 1, 120, 0)
		return 0
	case 0x0010: // WM_CLOSE: fechar no meio não cancela a troca de arquivos
		return 0
	case wmFim:
		pDestroyWindow.Call(h)
		return 0
	case 0x0002:
		pPostQuit.Call(0)
		return 0
	}
	r, _, _ := pDefWindowProc.Call(h, uintptr(m), w, l)
	return r
}

func comJanela(icone string, f func(func(float64, string))) {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	pDPIAware.Call()
	inst, _, _ := pModule.Call(0)
	ic, _, _ := pLoadImage.Call(0, uintptr(unsafe.Pointer(u16(icone))), 1, 0, 0, 0x50)
	cur, _, _ := pLoadCursor.Call(0, 32512)
	fundo, _, _ := pBrush.Call(corFundo)
	c := classe{proc: syscall.NewCallback(proc), inst: inst, icone: ic, iconeP: ic, curso: cur, fundo: fundo, nome: u16("ForaDoArAtualizador")}
	c.tam = uint32(unsafe.Sizeof(c))
	pRegisterClass.Call(uintptr(unsafe.Pointer(&c)))
	sw, _, _ := pMetrics.Call(0)
	sh, _, _ := pMetrics.Call(1)
	h, _, _ := pCreateWindow.Call(0x40000, uintptr(unsafe.Pointer(c.nome)), uintptr(unsafe.Pointer(u16("Fora do Ar"))), 0x80000000,
		(sw-larg)/2, (sh-alt)/2, larg, alt, 0, 0, inst, 0)
	if h == 0 {
		f(func(float64, string) {})
		return
	}
	go func() {
		visivel := false
		f(func(x float64, v string) {
			versao.Store(v)
			pct.Store(int64(x * 1000))
			if !visivel {
				visivel = true
				pPostMessage.Call(h, wmMostra, 0, 0)
			}
		})
		pPostMessage.Call(h, wmFim, 0, 0)
	}()
	var m mensagem
	for {
		r, _, _ := pGetMessage.Call(uintptr(unsafe.Pointer(&m)), 0, 0, 0)
		if int32(r) <= 0 {
			return
		}
		pTranslateMessage.Call(uintptr(unsafe.Pointer(&m)))
		pDispatchMessage.Call(uintptr(unsafe.Pointer(&m)))
	}
}
