# Publicar o Mesa na Play Store

O Mesa não se atualiza sozinho nem pede internet, então a versão da Play é o mesmo app.

## Gerar o arquivo

`gh workflow run play.yml -f build=<N> -f versao=<X.Y.Z>` guarda o `.aab` como artefato, assinado com a chave de envio dos secrets `PLAY_KEYSTORE_*`. O `<N>` precisa subir a cada envio.

O app da Play e o APK do GitHub têm chaves diferentes: um não atualiza o outro.

## Falta para publicar

- Conta de desenvolvedor e, em conta pessoal nova, teste fechado com 12 pessoas por 14 dias.
- Ficha da loja: ícone 512x512, imagem 1024x500, capturas e descrições.
- Política de privacidade: `docs/privacidade.md`, com link público.
- Formulários: classificação de conteúdo, público-alvo e segurança dos dados (nada coletado).
- Preço: um app publicado grátis não pode virar pago depois.
- Nomes de jogos registrados, como Uno e Magic: usar só para dizer que o app marca os pontos, sem logos e fora do título.
