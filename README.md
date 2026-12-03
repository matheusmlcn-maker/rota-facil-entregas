# RotaFácil Entregas

Aplicativo de apoio operacional para entregadores e motoristas de aplicativo, desenvolvido como **Projeto Semestral de Programação para Dispositivos Móveis - USCS**.

## Funcionalidades

- **Endereços (CEP):** consulta CEPs de oito dígitos e apresenta logradouro, bairro, localidade, UF e DDD.
- **Clima da Rota:** permite selecionar cidades do ABC Paulista e do centro de São Paulo e consultar temperatura, vento e condição climática atual.
- **Custos & Câmbio:** exibe a cotação comercial USD/BRL e calcula o custo estimado de combustível com base na distância, consumo médio e preço por litro.

## APIs integradas

- [ViaCEP](https://viacep.com.br/) — consulta de endereços por CEP.
- [Open-Meteo](https://open-meteo.com/) — previsão e condições meteorológicas atuais por coordenadas.
- [AwesomeAPI](https://docs.awesomeapi.com.br/api-de-moedas) — cotação comercial do dólar em reais.

As APIs são públicas e não exigem chave de acesso.

## Documentação do projeto

A pasta [`/docs`](docs/) será usada para armazenar a planilha de pesquisa de campo e o protótipo de baixa fidelidade.

## Executar

Com o Flutter instalado e configurado, na pasta `rota_facil_entregas/`, execute:

```sh
flutter pub get
flutter run
```
