import 'dart:io';

final class OpenApiValidationResult {
  const OpenApiValidationResult({required this.errors});

  final List<String> errors;

  bool get isValid => errors.isEmpty;
}

void main(List<String> args) {
  var shouldGenerate = false;
  var filePath = 'docs/generated/bff-openapi.yaml';

  for (final arg in args) {
    if (arg == '--generate') {
      shouldGenerate = true;
    } else if (arg.startsWith('--file=')) {
      filePath = arg.substring('--file='.length);
    } else if (arg == '--help' || arg == '-h') {
      stdout.writeln(
        'Usage: dart run tools/docs/validate_openapi.dart '
        '[--generate] [--file=docs/generated/bff-openapi.yaml]',
      );
      return;
    } else {
      stderr.writeln('Unknown argument: $arg');
      exitCode = 2;
      return;
    }
  }

  final targetFile = File(filePath);
  if (shouldGenerate) {
    final yaml = generateBffOpenApiYaml();
    targetFile.parent.createSync(recursive: true);
    targetFile.writeAsStringSync(yaml);
  }

  if (!targetFile.existsSync()) {
    stderr.writeln('OpenAPI file not found: $filePath');
    exitCode = 1;
    return;
  }

  final result = validateOpenApiYaml(targetFile.readAsStringSync());
  if (!result.isValid) {
    for (final error in result.errors) {
      stderr.writeln('ERROR: $error');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln('Validated $filePath (OpenAPI 3.1 OK)');
}

String generateBffOpenApiYaml() => _bffOpenApiYaml;

OpenApiValidationResult validateOpenApiYaml(String content) {
  final errors = <String>[];
  final lines = content.split('\n');

  final versionMatch = RegExp(r'^openapi:\s*(\S+)\s*$', multiLine: true).firstMatch(content);
  if (versionMatch == null) {
    errors.add('Missing top-level openapi version field.');
  } else {
    final version = versionMatch.group(1) ?? '';
    if (!version.startsWith('3.1.')) {
      errors.add('Expected OpenAPI 3.1.x version, found: $version');
    }
  }

  for (final section in const <String>['info:', 'paths:', 'components:']) {
    if (!lines.any((line) => line.trimRight() == section)) {
      errors.add('Missing required top-level section: $section');
    }
  }

  final infoBlock = _extractTopLevelBlock(lines, 'info:');
  if (!infoBlock.any((line) => RegExp(r'^\s{2}title:\s*\S').hasMatch(line))) {
    errors.add('info.title is required.');
  }
  if (!infoBlock.any((line) => RegExp(r'^\s{2}version:\s*\S').hasMatch(line))) {
    errors.add('info.version is required.');
  }

  final componentsBlock = _extractTopLevelBlock(lines, 'components:');
  final definedSchemas = _extractSubsectionKeys(componentsBlock, 'schemas:');
  final definedParameters = _extractSubsectionKeys(componentsBlock, 'parameters:');

  final pathsBlock = _extractTopLevelBlock(lines, 'paths:');
  final pathEntries = _splitIndentedSections(pathsBlock, indent: 2);
  if (pathEntries.isEmpty) {
    errors.add('paths must declare at least one endpoint.');
  }

  const allowedMethods = <String>{'get', 'post', 'put', 'patch', 'delete'};
  for (final entry in pathEntries.entries) {
    final pathKey = entry.key;
    if (!pathKey.startsWith('/')) {
      errors.add('Path key must start with /: $pathKey');
    }
    final operations = _splitIndentedSections(entry.value, indent: 4);
    if (operations.isEmpty) {
      errors.add('Path $pathKey declares no HTTP operations.');
      continue;
    }
    for (final op in operations.entries) {
      final method = op.key;
      if (!allowedMethods.contains(method)) {
        errors.add('Unsupported HTTP method "$method" on $pathKey');
        continue;
      }
      final opText = op.value.join('\n');
      if (!RegExp(r'^\s{6}responses:', multiLine: true).hasMatch(opText)) {
        errors.add('Operation $method $pathKey is missing responses block.');
      }
      final isMutatingPayment =
          pathKey.startsWith('/v1/payments/') &&
          const <String>{'post', 'put', 'patch', 'delete'}.contains(method);
      if (isMutatingPayment &&
          !opText.contains('IdempotencyKey') &&
          !opText.contains('Idempotency-Key')) {
        errors.add(
          'Mutating payment operation $method $pathKey must declare Idempotency-Key header.',
        );
      }
    }
  }

  final schemasBlock = _extractSubsectionLines(componentsBlock, 'schemas:');
  final schemaEntries = _splitIndentedSections(schemasBlock, indent: 4);
  for (final schemaEntry in schemaEntries.entries) {
    final schemaName = schemaEntry.key;
    final propsLines = _extractSubsectionLines(schemaEntry.value, 'properties:');
    final properties = _splitIndentedSections(propsLines, indent: 8);
    for (final prop in properties.entries) {
      final propName = prop.key;
      if (!propName.endsWith('Minor')) {
        continue;
      }
      final propText = prop.value
          .join('\n')
          .replaceFirst(RegExp(r'^\s+type:\s*array\s*\n\s+items:\s*\n', multiLine: true), '');
      final typeMatch = RegExp(r'^\s+type:\s*(\S+)', multiLine: true).firstMatch(propText);
      final formatMatch = RegExp(r'^\s+format:\s*(\S+)', multiLine: true).firstMatch(propText);
      if (typeMatch?.group(1) != 'integer') {
        errors.add(
          'Monetary field $schemaName.$propName must have type: integer '
          '(found: ${typeMatch?.group(1) ?? 'missing'}).',
        );
      }
      if (formatMatch?.group(1) != 'int64') {
        errors.add(
          'Monetary field $schemaName.$propName must have format: int64 '
          '(found: ${formatMatch?.group(1) ?? 'missing'}).',
        );
      }
    }
  }

  final refPattern = RegExp(
    r'''\$ref:\s*['"]?#/components/(schemas|parameters)/([A-Za-z0-9_]+)['"]?''',
  );
  for (final match in refPattern.allMatches(content)) {
    final kind = match.group(1) ?? '';
    final target = match.group(2) ?? '';
    final exists = kind == 'schemas'
        ? definedSchemas.contains(target)
        : definedParameters.contains(target);
    if (!exists) {
      errors.add('Unresolved \$ref: #/components/$kind/$target');
    }
  }

  if (RegExp(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}').hasMatch(content)) {
    errors.add('OpenAPI contract must not contain non-deterministic timestamps.');
  }

  return OpenApiValidationResult(errors: errors);
}

List<String> _extractTopLevelBlock(List<String> lines, String header) {
  final result = <String>[];
  var capturing = false;
  for (final line in lines) {
    final trimmed = line.trimRight();
    if (!capturing) {
      if (trimmed == header) {
        capturing = true;
      }
      continue;
    }
    if (trimmed.isNotEmpty && !trimmed.startsWith(' ')) {
      break;
    }
    result.add(line);
  }
  return result;
}

List<String> _extractSubsectionLines(List<String> blockLines, String header) {
  final result = <String>[];
  var capturing = false;
  var headerIndent = 0;
  for (final line in blockLines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      continue;
    }
    final indent = _leadingSpaces(line);
    if (!capturing) {
      if (trimmed == header) {
        capturing = true;
        headerIndent = indent;
      }
      continue;
    }
    if (indent <= headerIndent) {
      break;
    }
    result.add(line);
  }
  return result;
}

Set<String> _extractSubsectionKeys(List<String> blockLines, String header) {
  final subLines = _extractSubsectionLines(blockLines, header);
  if (subLines.isEmpty) {
    return <String>{};
  }
  final minIndent = _leadingSpaces(subLines.first);
  return _splitIndentedSections(subLines, indent: minIndent).keys.toSet();
}

Map<String, List<String>> _splitIndentedSections(List<String> lines, {required int indent}) {
  final sections = <String, List<String>>{};
  String? currentKey;
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      continue;
    }
    final leading = _leadingSpaces(line);
    if (leading == indent && trimmed.endsWith(':')) {
      final key = trimmed.substring(0, trimmed.length - 1).trim();
      currentKey = key;
      sections[key] = <String>[];
    } else if (currentKey != null && leading > indent) {
      sections[currentKey]?.add(line);
    }
  }
  return sections;
}

int _leadingSpaces(String line) {
  var count = 0;
  while (count < line.length && line[count] == ' ') {
    count++;
  }
  return count;
}

const String _bffOpenApiYaml = r'''
openapi: 3.1.0
info:
  title: POS Cloud BFF Payment Gateway API
  version: 1.0.0
  description: >
    Deterministic OpenAPI 3.1 contract for POS Cloud BFF payment intents,
    inquiries, holds/releases, voids, refunds, and acquirer clearing snapshots.
    All monetary values are integer minor units (int64) of the
    store currency returned by /v1/terminal/config.
paths:
  /v1/clearing/batches/{batchId}/summary:
    get:
      operationId: fetchClearingSummary
      summary: Fetch acquirer clearing totals for a settlement batch
      parameters:
        - name: batchId
          in: path
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Acquirer clearing summary
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/AcquirerClearingSummary'
        '404':
          description: Clearing batch not found
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayErrorResponse'
  /v1/payments/authorize:
    post:
      operationId: authorizePayment
      summary: Authorize an idempotent payment intent
      parameters:
        - $ref: '#/components/parameters/IdempotencyKey'
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/GatewayPaymentRequest'
      responses:
        '200':
          description: Payment authorization outcome
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayPaymentResult'
        '408':
          description: Authorization timeout (UNKNOWN_TIMEOUT)
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayPaymentResult'
  /v1/payments/holds:
    post:
      operationId: holdPayment
      summary: Place an idempotent pre-authorization hold
      parameters:
        - $ref: '#/components/parameters/IdempotencyKey'
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/GatewayPaymentRequest'
      responses:
        '200':
          description: Hold placement outcome
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayPaymentResult'
  /v1/payments/holds/{gatewayIntentId}/commit:
    post:
      operationId: commitHold
      summary: Commit an existing pre-authorization hold
      parameters:
        - $ref: '#/components/parameters/IdempotencyKey'
        - $ref: '#/components/parameters/GatewayIntentId'
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/HoldActionRequest'
      responses:
        '200':
          description: Hold commit outcome
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayPaymentResult'
  /v1/payments/holds/{gatewayIntentId}/release:
    post:
      operationId: releaseHold
      summary: Release an existing pre-authorization hold
      parameters:
        - $ref: '#/components/parameters/IdempotencyKey'
        - $ref: '#/components/parameters/GatewayIntentId'
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/HoldActionRequest'
      responses:
        '200':
          description: Hold release outcome
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayPaymentResult'
  /v1/payments/status:
    get:
      operationId: queryPaymentStatusByIdempotencyKey
      summary: Query payment status by idempotency key
      parameters:
        - $ref: '#/components/parameters/IdempotencyKey'
        - name: idempotencyKey
          in: query
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Current payment leg status
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayPaymentResult'
  /v1/payments/{gatewayIntentId}/refund:
    post:
      operationId: refundPayment
      summary: Refund a settled payment intent in integer minor units
      parameters:
        - $ref: '#/components/parameters/IdempotencyKey'
        - $ref: '#/components/parameters/GatewayIntentId'
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/RefundPaymentRequest'
      responses:
        '200':
          description: Refund outcome
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayPaymentResult'
  /v1/payments/{gatewayIntentId}/status:
    get:
      operationId: queryPaymentStatusByIntentId
      summary: Query payment status by gateway intent identifier
      parameters:
        - $ref: '#/components/parameters/IdempotencyKey'
        - $ref: '#/components/parameters/GatewayIntentId'
        - name: idempotencyKey
          in: query
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Current payment leg status
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayPaymentResult'
  /v1/payments/{gatewayIntentId}/void:
    post:
      operationId: voidPayment
      summary: Void an unsettled payment intent
      parameters:
        - $ref: '#/components/parameters/IdempotencyKey'
        - $ref: '#/components/parameters/GatewayIntentId'
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/VoidPaymentRequest'
      responses:
        '200':
          description: Void outcome
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/GatewayPaymentResult'
  /v1/terminal/config:
    get:
      operationId: fetchTerminalConfig
      summary: Fetch terminal details and store money settings
      responses:
        '200':
          description: Terminal configuration
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TerminalConfig'
components:
  parameters:
    GatewayIntentId:
      name: gatewayIntentId
      in: path
      required: true
      schema:
        type: string
    IdempotencyKey:
      name: Idempotency-Key
      in: header
      required: true
      description: Client-generated UUIDv7 idempotency key persisted in the WAL.
      schema:
        type: string
  schemas:
    AcquirerClearingSummary:
      type: object
      required:
        - batchId
        - cardTotalMinor
        - qrisWalletTotalMinor
      properties:
        batchId:
          type: string
        cardTotalMinor:
          type: integer
          format: int64
          minimum: 0
        qrisWalletTotalMinor:
          type: integer
          format: int64
          minimum: 0
    Currency:
      type: object
      required:
        - code
        - symbol
        - decimalDigits
        - groupSeparator
        - decimalSeparator
      properties:
        code:
          $ref: '#/components/schemas/CurrencyCode'
        decimalDigits:
          type: integer
          minimum: 0
        decimalSeparator:
          type: string
        groupSeparator:
          type: string
        symbol:
          type: string
    CurrencyCode:
      type: string
      description: ISO 4217 code of the store currency.
      pattern: '^[A-Z]{3}$'
    GatewayErrorResponse:
      type: object
      required:
        - errorCode
        - message
      properties:
        errorCode:
          type: string
        message:
          type: string
    GatewayPaymentRequest:
      type: object
      required:
        - orderId
        - paymentLegId
        - idempotencyKey
        - tenderType
        - amountMinor
        - currency
      properties:
        amountMinor:
          type: integer
          format: int64
          minimum: 1
        currency:
          $ref: '#/components/schemas/CurrencyCode'
        idempotencyKey:
          type: string
        maskedCardHash:
          type: string
        orderId:
          type: string
        paymentLegId:
          type: string
        tenderType:
          $ref: '#/components/schemas/TenderType'
    GatewayPaymentResult:
      type: object
      required:
        - state
        - serverEventSeq
      properties:
        approvalCode:
          type: string
        errorCode:
          type: string
        errorMessage:
          type: string
        gatewayIntentId:
          type: string
        qrPayload:
          type: string
        serverEventSeq:
          type: integer
          format: int64
          minimum: 0
        state:
          $ref: '#/components/schemas/PaymentLegState'
    HoldActionRequest:
      type: object
      required:
        - gatewayIntentId
        - idempotencyKey
      properties:
        gatewayIntentId:
          type: string
        idempotencyKey:
          type: string
    PaymentLegState:
      type: string
      enum:
        - INITIATED
        - IN_FLIGHT
        - HELD
        - UNKNOWN_TIMEOUT
        - COMPENSATING
        - PAID
        - SETTLED
        - REVERSED
        - FAILED
        - EXPIRED
    RefundPaymentRequest:
      type: object
      required:
        - gatewayIntentId
        - amountMinor
        - currency
        - reasonCode
      properties:
        amountMinor:
          type: integer
          format: int64
          minimum: 1
        currency:
          $ref: '#/components/schemas/CurrencyCode'
        gatewayIntentId:
          type: string
        reasonCode:
          type: string
    StoreMoneySettings:
      type: object
      required:
        - currency
        - tax
        - cashRoundingStepMinor
        - quickCashMinor
        - customAmountPresetsMinor
        - offlineMaxSingleTicketMinor
        - offlineMaxCumulativeExposureMinor
      properties:
        cashRoundingStepMinor:
          type: integer
          format: int64
          minimum: 1
        currency:
          $ref: '#/components/schemas/Currency'
        customAmountPresetsMinor:
          type: array
          items:
            type: integer
            format: int64
            minimum: 1
        offlineMaxCumulativeExposureMinor:
          type: integer
          format: int64
          minimum: 0
        offlineMaxSingleTicketMinor:
          type: integer
          format: int64
          minimum: 0
        quickCashMinor:
          type: array
          items:
            type: integer
            format: int64
            minimum: 1
        tax:
          $ref: '#/components/schemas/TaxRule'
    TaxRule:
      type: object
      required:
        - label
        - basisPoints
      properties:
        basisPoints:
          type: integer
          minimum: 0
        label:
          type: string
    TenderType:
      type: string
      enum:
        - edcCard
        - qris
        - virtualAccount
        - cash
    BookingHours:
      type: object
      description: >-
        Times a reseller can book, in minutes after midnight. Omit it when the
        store takes no reseller bookings.
      required:
        - opensAtMinute
        - closesAtMinute
        - slotMinutes
      properties:
        closesAtMinute:
          type: integer
          minimum: 1
          maximum: 1440
        opensAtMinute:
          type: integer
          minimum: 0
          maximum: 1439
        slotMinutes:
          type: integer
          minimum: 1
    TerminalConfig:
      type: object
      required:
        - terminalId
        - storeName
        - branchCode
        - registerLabel
        - defaultFloatMinor
        - inventoryTrackingEnabled
        - moneySettings
      properties:
        bookingHours:
          $ref: '#/components/schemas/BookingHours'
        branchCode:
          type: string
        defaultFloatMinor:
          type: integer
          format: int64
          minimum: 0
        inventoryTrackingEnabled:
          type: boolean
        moneySettings:
          $ref: '#/components/schemas/StoreMoneySettings'
        registerLabel:
          type: string
        storeName:
          type: string
        terminalId:
          type: string
    VoidPaymentRequest:
      type: object
      required:
        - gatewayIntentId
        - reasonCode
      properties:
        gatewayIntentId:
          type: string
        reasonCode:
          type: string
''';
