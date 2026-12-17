# Plated · Da despensa ao prato

**Daniil Kachkovskyy · a22405296 · Sistemas Móveis Empresariais · Projeto 2**

[Ver demonstração Android](docs/demo.mp4)

## 1. O projeto

O Plated é uma aplicação Android para guardar receitas e decidir o que cozinhar durante a semana. A ideia surgiu de uma pergunta que faço muitas vezes antes de ir às compras. O que consigo preparar com os ingredientes que já tenho em casa?

A coleção pessoal permite procurar um prato pelo nome ou por um ingrediente. Quando encontro uma receita que quero repetir, marco-a como favorita. Se ainda estiver indeciso, posso pedir uma sugestão em «Surpreende-me» ou procurar receitas externas e adaptar as quantidades antes de as guardar.

Na cozinha, posso fotografar as etapas da preparação, gravar um vídeo curto e associar esses ficheiros à receita. Para adicionar um produto embalado, posso ler o código de barras com a câmara. Se o produto não constar da base de dados, continuo a poder escrever o nome à mão.

No plano semanal, seleciono um dia e escolho uma receita para cada refeição. O almoço e o jantar partilham as mesmas opções, enquanto o pequeno-almoço e o lanche têm filtros próprios. A lista de compras junta os ingredientes das refeições planeadas e permite assinalar o que já comprei.

Cada conta tem a sua coleção. Ao iniciar sessão noutro dispositivo com a mesma conta, posso voltar a consultar as receitas guardadas no Firebase.

| Receitas | Detalhe | Ingredientes |
|---|---|---|
| ![Coleção](docs/1.png) | ![Receita](docs/2.png) | ![Edição](docs/3.png) |
| **Fotografias e vídeo** | **Plano semanal** | **Compras** |
| ![Multimédia](docs/4.png) | ![Plano](docs/5.png) | ![Lista](docs/6.png) |

## 2. Funcionalidades

- Registo, entrada por email ou GitHub, recuperação da palavra-passe, perfil, saída e escolha de tema.
- Criação, consulta, edição e eliminação de receitas, favoritos, pesquisa e filtros.
- Descoberta e importação de receitas, sugestões aleatórias, despensa, preferências alimentares e substituições.
- Partilha de receitas por código QR ou texto, leitura de códigos de barras e QR, captura de imagens e vídeo, seleção na galeria e reprodução de vídeo.
- Estimativas de energia, proteína, hidratos de carbono e gordura, planeamento por semana e lista de compras com progresso.

## 3. Arquitetura

Em lib, main.dart inicializa a aplicação. models converte os dados entre Dart e Firestore, screens contém os ecrãs e widgets reúne componentes reutilizáveis. services concentra os pedidos HTTP, o acesso ao Firebase e os cálculos. providers gere a autenticação e o tema com ChangeNotifier. DataProvider mantém o fluxo de receitas e aplica a pesquisa e os filtros. O Provider disponibiliza o serviço de dados da conta ativa. StreamBuilder atualiza a interface quando os documentos mudam. Os formulários mantêm o estado temporário localmente.

## 4. Instalação Android

1. Instalar Flutter 3.47.5 com Dart 3.13.4 e Android SDK. Confirmar com `flutter doctor`.
2. Registar `com.example.projeto1` num projeto Firebase. Adicionar a impressão SHA-1 da assinatura e colocar o ficheiro de configuração em `android/app/google-services.json`. Este ficheiro fica fora do Git.
3. Ativar Email/Password e GitHub em Authentication. Na aplicação OAuth do GitHub usar o callback indicado pelo Firebase. Configurar o ID e o segredo do cliente na consola Firebase.
4. Criar a base Firestore (default) e publicar `firestore.rules` em Firestore. Criar o bucket de Storage com faturação ativa e publicar `storage.rules` em Storage. Confirmar que o JSON corresponde ao bucket criado.
5. Ligar um dispositivo com depuração USB ou iniciar um emulador. Na raiz executar

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

A pesquisa nutricional usa DEMO_KEY por omissão. Para usar uma chave própria, passar `--dart-define=USDA_KEY=VALOR` ao executar a aplicação. Uma chave incorporada na aplicação pode ser extraída.

## 5. Firebase

Authentication identifica a conta. No Firestore, todos os caminhos abaixo partem de `users/{uid}/` e as regras comparam o UID da sessão com o do caminho.

| Caminho | Conteúdo |
|---|---|
| recipes/{id} | name, category, cookingTime, ingredients, ingredientRows, instructions e isFavorite |
| mealPlans/{day} | Identificadores das receitas por refeição |
| shoppingLists/{week} | Artigos assinalados e data de atualização. A lista é calculada a partir do plano |
| settings/appearance | Tema claro, escuro ou do sistema, associado à conta |
| settings/pantry | Ingredientes disponíveis, exclusões e preferências |

Uma transação verifica a refeição antes de a alterar. A opção «Limpar semana» pede confirmação e remove os sete documentos diários e as marcações de compras numa única escrita em lote.

O Storage usa `users/{uid}/recipes/{id}/`. As regras exigem uma conta proprietária não anónima. Os ficheiros photo1 a photo6 aceitam JPEG, PNG ou WebP até 3 MiB cada. tutorial aceita MP4 até 25 MiB. A gravação dura até 30 segundos. A aplicação consulta os ficheiros diretamente na pasta da receita.

## 6. API REST

O Plated guarda respostas JSON públicas até 512 KiB na cache temporária do dispositivo durante 12 horas, com 64 posições. A chave USDA é excluída dos identificadores. O sistema pode libertar este espaço antes do prazo. Os pedidos com erro não ficam em cache.

Pedidos GET e exemplos reduzidos de JSON para ilustrar o formato.

- [TheMealDB](https://www.themealdb.com/api.php) — `/api/json/v1/1/search.php?s=chicken` ou `?f=c`. A importação associa cada ingrediente à medida correspondente. Exemplo `{"meals":[{"strMeal":"Chicken","strIngredient1":"Rice","strMeasure1":"100 g"}]}`.
- [Open Food Facts](https://world.openfoodfacts.org/) — `/api/v2/product/{codigo}.json?fields=product_name_pt,product_name`. Dá prioridade ao nome português. Exemplo `{"product":{"product_name":"Pepsi"}}`.
- [USDA FoodData Central](https://api.nal.usda.gov/fdc/v1/foods/search) — `/fdc/v1/foods/search` com api_key, query, dataType=SR Legacy e pageSize=12. Exemplo `{"foods":[{"description":"Apple","foodNutrients":[{"nutrientId":1008,"unitName":"KCAL","value":52}]}]}`.

## 7. Tecnologias

Flutter 3.47.5, Dart 3.13.4 e Android. Versões declaradas no pubspec.yaml

- firebase_core 4.2.0, firebase_auth ^6.1.1, cloud_firestore 6.0.3 e firebase_storage ^13.0.3
- provider 6.0.0, http 1.1.0, qr_flutter 4.1.0, mobile_scanner ^7.5.1, image_picker ^1.2.4 e video_player ^2.14.1

## 8. Dificuldades e soluções

Na página da receita, o qr_flutter gera um código com o nome, a categoria, o tempo, os ingredientes, as quantidades e a preparação. No ecrã inicial, «Ler receita» permite ler o QR ou colar o código e rever a receita antes de guardar uma cópia. Para receitas longas, utiliza-se o código de texto. O código não inclui o identificador da conta, os favoritos nem os ficheiros multimédia. Usei o mobile_scanner para ler tanto estes códigos como os códigos de barras dos produtos. O autor do [qr_code_scanner](https://pub.dev/packages/qr_code_scanner) colocou o pacote em modo de manutenção e apresenta o mobile_scanner como sucessor. O leitor valida o conteúdo antes de mostrar a pré-visualização.

Ao filtrar os favoritos, o número de resultados estava certo mas apareciam as primeiras receitas da coleção. Corrigi a leitura para usar a lista filtrada. Aprendi que a contagem e o acesso por índice têm de usar a mesma origem.

Em «Surpreende-me», o callback de setState devolvia um Future. Separei o pedido assíncrono da atualização do estado. Na galeria, um erro 403 ajudou-me a distinguir as regras do Firestore das regras do Storage.

## 9. Limitações e melhorias

A estimativa energética depende da identificação dos alimentos e de quantidades em g ou kg. Os macronutrientes sem valores disponíveis aparecem como «sem dados». Uma melhoria seria converter medidas caseiras e calcular valores por dose. Também gostaria de estimar o custo das compras e filtrar receitas por orçamento.

## 10. Créditos

Desenvolvimento por Daniil Kachkovskyy. Materiais práticos de Sistemas Móveis Empresariais. Dados e imagens de descoberta do TheMealDB, identificação de produtos pelo Open Food Facts e dados energéticos do USDA FoodData Central. Ícones Material do Flutter. Fotografias e vídeos pessoais fornecidos pelo utilizador.
