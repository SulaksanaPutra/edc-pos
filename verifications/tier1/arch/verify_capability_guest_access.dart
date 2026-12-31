import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  const contractPath = 'lib/core/capabilities/contracts/pos_capability.dart';
  final declarationRx = RegExp(r'\bSet<AccessMode>\s+get\s+allowedAccessModes\s*;');
  final overrideRx = RegExp(r'\bSet<AccessMode>\s+get\s+allowedAccessModes\s*(?:=>|\{)');
  final usageRx = RegExp(r'\.allowedAccessModes\b');
  final capabilityDirRx = RegExp(r'^lib/features/[^/]+/capabilities/.*_capability\.dart$');

  var hasContract = false;
  var isEnforced = false;

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    if (rel == contractPath) {
      hasContract = true;
      if (!declarationRx.hasMatch(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-15',
            file: rel,
            line: 1,
            message:
                'PosCapability must declare "Set<AccessMode> get allowedAccessModes;" without a '
                'default so every capability states who can see it.',
          ),
        );
      }
      continue;
    }

    if (rel.startsWith('lib/core/') && usageRx.hasMatch(clean)) {
      isEnforced = true;
    }

    if (capabilityDirRx.hasMatch(sharedLayerPath(rel)) && !overrideRx.hasMatch(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'ARCH-15',
          file: rel,
          line: 1,
          message:
              'Capability must override allowedAccessModes to state whether self-checkout guests '
              'can use it.',
        ),
      );
    }
  }

  if (hasContract && !isEnforced) {
    violations.add(
      GateViolation(
        ruleId: 'ARCH-15',
        file: contractPath,
        line: 1,
        message:
            'No code in lib/core/ reads allowedAccessModes, so the declared access is never '
            'enforced. Filter capabilities by access mode centrally.',
      ),
    );
  }

  finishGate('ARCH-15', violations);
}
