import 'package:dio/dio.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/master_data_dao.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/reseller_account_port.dart';

final class ResellerBffAdapter implements ResellerAccountPort {
  ResellerBffAdapter({required Dio dio, required PosDatabase database})
    : _dio = dio,
      _masterData = MasterDataDao(database);

  static const String _noLocalPin = 'reseller:signs-in-online';

  final Dio _dio;
  final MasterDataDao _masterData;

  @override
  Future<Result<ResellerSession>> signIn({
    required String resellerCode,
    required String pin,
  }) async {
    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/resellers/sessions',
        data: <String, Object?>{'resellerCode': resellerCode.trim(), 'pin': pin},
      );
      final session = _parseSession(response.data);
      await _masterData.saveReseller(session.reseller);
      return Ok<ResellerSession>(session);
    } on DioException catch (error) {
      return _signInError(
        error.response?.statusCode == 401
            ? NoticeCode.resellerSignInRefused
            : NoticeCode.resellerSignInUnavailable,
      );
    } on Object {
      return _signInError(NoticeCode.resellerSignInUnavailable);
    }
  }

  ResellerSession _parseSession(Map<String, Object?>? json) {
    return ResellerSession(
      accessToken: _requireText(json, 'accessToken'),
      reseller: Operator(
        id: _requireText(json, 'resellerId'),
        displayName: _requireText(json, 'displayName'),
        shortName: _requireText(json, 'shortName'),
        role: OperatorRole.reseller,
        pinHash: _noLocalPin,
        isActive: false,
      ),
    );
  }

  String _requireText(Map<String, Object?>? json, String key) {
    final value = json?[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    throw FormatException('Missing or invalid $key');
  }

  Err<ResellerSession> _signInError(NoticeCode code) => Err<ResellerSession>(
    ResultError(
      code: code.wireValue,
      message: 'Reseller sign-in did not complete.',
      retryable: code == NoticeCode.resellerSignInUnavailable,
    ),
  );
}
