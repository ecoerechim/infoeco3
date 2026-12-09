import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/features/cooperados/data/models/cooperado_model.dart';
import 'package:infoeco_client/features/cooperativas/data/models/cooperativa_model.dart';

void main() {
  group('Administrative status payloads', () {
    test('cooperative status is read from the API and not included in updates',
        () {
      final model = CooperativaModel(
        nome: 'Cooperativa Teste',
        cnpj: '12345678000199',
        email: 'teste@example.com',
        telefone: '',
        endereco: '',
        status: CooperativaStatus.ativa,
      );

      expect(model.toCreatePayload().containsKey('status'), isFalse);
      expect(model.toUpdatePayload().containsKey('status'), isFalse);
      expect(
        CooperativaModel.fromJson({'ativa': true}).status,
        CooperativaStatus.ativa,
      );
      expect(
        CooperativaModel.fromJson({'ativa': false}).status,
        CooperativaStatus.inativa,
      );
      expect(
        CooperativaModel.fromJson({'ativa': 'true'}).status,
        CooperativaStatus.ativa,
      );
    });

    test('serializes and parses rejected cooperado status', () {
      final model = CooperadoModel(
        nome: 'Cooperado Teste',
        cpf: '12345678900',
        telefone: '',
        email: 'teste@example.com',
        status: CooperadoStatus.rejeitado,
      );

      expect(model.toCreatePayload().containsKey('status'), isFalse);
      expect(model.toUpdatePayload()['status'], 'REJEITADO');
      expect(
        CooperadoModel.fromJson({'status': 'REJEITADO'}).status,
        CooperadoStatus.rejeitado,
      );
    });
  });
}
