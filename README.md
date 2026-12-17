# Plated | Projeto 2
**Daniil Kachkovskyy · a22405296 · Sistemas Móveis Empresariais**

## Etapa 1 — Contas
Esta versão mantém a coleção de receitas, os favoritos e a descoberta do Projeto 1. Acrescenta registo, início de sessão por email ou GitHub, recuperação de palavra-passe, perfil e escolha de tema. O tema volta à preferência do sistema ao reiniciar.

## Configuração Android
1. Preparar Flutter 3.47.5 e o Android SDK. Registar com.example.projeto1 no Firebase. Colocar google-services.json em android/app apenas na máquina local. O ficheiro está excluído do Git.
2. Ativar Email/Password em Authentication. Para o GitHub, criar uma OAuth App em GitHub Developer Settings com o endereço de retorno indicado pelo Firebase. Configurar Client ID e Client Secret na consola Firebase. Adicionar a impressão SHA-1 da assinatura Android às definições da aplicação. Não guardar segredos no repositório.
3. Criar Firestore (default) e aplicar firestore.rules numa base própria. Para continuar com o Projeto 1, reutilizar a configuração existente.
4. Executar flutter pub get, flutter analyze, flutter test e flutter run.
5. Se o dispositivo ainda tiver a sessão anónima antiga, associar um email novo antes de terminar sessão. A associação mantém o UID e as receitas. Uma instalação nova mostra o ecrã de entrada.

## Organização
AuthService gere credenciais e observa userChanges. AuthProvider expõe o estado dos pedidos e mensagens. SettingsProvider gere o tema. O Provider de FirestoreService é recriado quando o UID muda. Cada receita pertence a users/{uid}/recipes/{id}. A interface acompanha a coleção e os detalhes através de StreamBuilder.

## Validação manual
Confirmar o UID antes e depois da associação. Reiniciar, abrir uma receita e testar favoritos. Terminar sessão, criar uma segunda conta e verificar que a coleção é independente. Testar recuperação por email e entrada com GitHub após configurar os fornecedores.

## Próximas etapas
Multimédia, funcionalidades do dispositivo, planeamento semanal, compras, nutrição e documentação da demonstração permanecem em desenvolvimento.

## Integração HTTP
O [TheMealDB](https://www.themealdb.com/api.php) permite experimentar novas receitas sem transcrever todos os ingredientes. O serviço usa a chave educativa 1 e pedidos GET ao endereço https://www.themealdb.com/api/json/v1/1/search.php com dois parâmetros alternativos.

- s=chicken pesquisa pelo nome.
- f=c pesquisa pela inicial. Para as sugestões, a aplicação consulta três iniciais, elimina nomes repetidos e baralha a seleção localmente. Evita repetir o último prato ao iniciar um novo ciclo.

O serviço associa cada ingrediente à respetiva medida e descodifica a resposta JSON. O limite é de 12 segundos por pedido. A interface distingue ausência de resultados e falha do pedido e permite tentar novamente. As imagens são apresentadas na descoberta e não são guardadas na coleção pessoal.


