class_name Textura
extends RefCounted
## Lê uma textura. Nas fotos tiradas sem placa de vídeo (variável FOTO_SEM_GPU), descomprime antes:
## o desenho por software é muito lento com BC7. No jogo normal não faz nada a mais.

static var _pronta := {}


static func ler(caminho: String) -> Texture2D:
	if not OS.has_environment("FOTO_SEM_GPU"):
		return load(caminho)
	if not _pronta.has(caminho):
		var im := (load(caminho) as Texture2D).get_image()
		im.decompress()
		if not im.has_mipmaps():
			im.generate_mipmaps()
		_pronta[caminho] = ImageTexture.create_from_image(im)
	return _pronta[caminho]
