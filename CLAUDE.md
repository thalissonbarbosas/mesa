# Mesa

Marcador de pontos em Flutter, Android primeiro, dados só no aparelho (`shared_preferences`), sem rede. ID do app: `com.thalissonbarbosa.mesa` (definitivo). A pasta `android/` é gerada no CI com `flutter create`.

## Estrutura

- `lib/games.dart`: os 50 jogos, cada um só uma configuração.
- `lib/models.dart` e `lib/logic.dart`: estado da partida, regras de vitória e cálculos.
- `lib/store.dart`: salvar, carregar, desfazer e histórico.
- `lib/screens/home_screen.dart`: menu de baixo com `matches_tab` (em andamento e terminadas), Novo jogo no meio e `settings_tab`.
- `lib/screens/`: `duel_screen` (truco, sueca), `counter_screen` (vida, níveis, fichas, meta), `sheet_screen` (rodadas: buraco, uno), `categories_screen` (yahtzee, 7 wonders).
- `docs/pesquisa.md`: queixas dos usuários e verificação das regras.

## Testes

- `flutter analyze` e `flutter test` antes de cada commit; os dois precisam passar.
- Regra de vitória, pontuação e desfazer ficam em `lib/logic.dart`, `lib/models.dart` e `lib/store.dart`, sem widget. Cada regra nova ou corrigida ganha teste em `test/` com o valor esperado escrito à mão, nunca calculado pelo código testado.
- Jogo novo em `lib/games.dart` ganha um caso que joga uma partida curta até o vencedor.
- Mudança de tela ou de cor ganha `testWidgets` quando o texto, a ordem ou a cor de destaque muda o que a pessoa vê.
- Corrigir bug começa por um teste que falha.

## Boas práticas

- Cores só por `AppColors` em `lib/theme.dart`; não acrescente `Color(0x...)` solto em tela (restam alguns cinzas nas planilhas). `accent` é o destaque, `danger` é só erro, `highlight` é o líder nos totais.
- Visual claro, neutros azulados, destaque azul-marinho, fonte Space Grotesk. A marca são duas placas e um ponto (`lib/widgets/brand.dart`), e a partida mais recente usa a mesma forma no placar.
- Ícone do launcher: `adaptive_icon_foreground_inset: 2` no `pubspec.yaml`; o padrão de 16% encolhe o símbolo.
- Texto da interface em português, sem exclamação e sem ponto final em rótulos.
- Uma responsabilidade por arquivo; telas só montam widgets, regra fica fora delas.
- Sem comentários no código: o nome e uma função menor carregam o sentido. O motivo vai na descrição do PR.
- Sem dependência nova para poucas linhas; sem permissão de internet.

## Git e CI

- Base `main`; branches `feature/<slug>`, `bugfix/<slug>`, `fix/<slug>` ou `chore/<slug>`, em kebab-case, nunca `claude`.
- Commits convencionais, um assunto cada (`fix(theme): ...`); sem `Co-Authored-By`; nunca `--no-verify`.
- Um PR por assunto, merge squash só com o go do Thalisson.
- CI e build rodam só à mão: `gh workflow run ci.yml --ref <branch>` para analyze e test; `gh workflow run build-android.yml -f numero=<N>` gera o APK e o release `alpha-<N>`, com versionCode 100 + N. Nunca gatilho em push ou PR.
- A chave de assinatura nunca entra no repo: o CI lê os secrets `ANDROID_KEYSTORE_BASE64` e `ANDROID_KEYSTORE_PASSWORD`. A Play Store usa outra chave.
- Nenhum dado de pessoa, chave de assinatura ou `.env` entra no repo.
