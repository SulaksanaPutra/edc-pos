import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/error/listener.dart';
import 'package:custom_lint_builder/custom_lint_builder.dart';

/// Entrypoint for `custom_lint` (enable under `analyzer: plugins: [custom_lint]` in root analysis_options.yaml).
PluginBase createPlugin() => _AegisTillLintsPlugin();

class _AegisTillLintsPlugin extends PluginBase {
  @override
  List<LintRule> getLintRules(CustomLintConfigs configs) => const [
        AegisZeroDoubleDomainRule(),
        AegisNoTextStyleFontSizeRule(),
        AegisStrictImmutabilityAstRule(),
        AegisExhaustiveSwitchAstRule(),
      ];
}

/// AST-backed STY-02 / FIN-01: Catches BOTH explicit `double`/`num` AND type-inferred floats (`var r = 1 / 2`) in lib/domain/.
class AegisZeroDoubleDomainRule extends DartLintRule {
  const AegisZeroDoubleDomainRule()
      : super(
          code: const LintCode(
            name: 'aegis_zero_double_domain',
            problemMessage: 'Floating-point type (double/num) is strictly forbidden in lib/domain/. Use int minor units or bps.',
          ),
        );

  @override
  void run(CustomLintResolver resolver, ErrorReporter reporter, CustomLintContext context) {
    if (!resolver.path.replaceAll('\\', '/').contains('/lib/domain/')) return;
    context.registry.addVariableDeclaration((node) {
      final type = node.declaredElement?.type;
      if (type != null && (type.isDartCoreDouble || type.isDartCoreNum)) {
        reporter.atNode(node, code);
      }
    });
  }
}

/// AST-backed TOK-03: Catches TextStyle(fontSize: ...) regardless of formatting or nested parentheses.
class AegisNoTextStyleFontSizeRule extends DartLintRule {
  const AegisNoTextStyleFontSizeRule()
      : super(
          code: const LintCode(
            name: 'aegis_no_raw_textstyle_fontsize',
            problemMessage: 'Raw TextStyle(fontSize: ...) is forbidden in lib/features/. Use AegisTypography.* or textTheme.',
          ),
        );

  @override
  void run(CustomLintResolver resolver, ErrorReporter reporter, CustomLintContext context) {
    if (!resolver.path.replaceAll('\\', '/').contains('/lib/features/')) return;
    context.registry.addInstanceCreationExpression((node) {
      if (node.constructorName.type.name2.lexeme != 'TextStyle') return;
      for (final arg in node.argumentList.arguments) {
        if (arg is NamedExpression && arg.name.label.name == 'fontSize') {
          reporter.atNode(arg, code);
        }
      }
    });
  }
}

/// AST-backed STY-03: Inspects actual FieldDeclaration nodes (zero false positives on `bool operator ==`).
class AegisStrictImmutabilityAstRule extends DartLintRule {
  const AegisStrictImmutabilityAstRule()
      : super(
          code: const LintCode(
            name: 'aegis_strict_immutability',
            problemMessage: 'Mutable non-final fields are forbidden in domain entities, value objects, and BLoC states/events.',
          ),
        );

  @override
  void run(CustomLintResolver resolver, ErrorReporter reporter, CustomLintContext context) {
    final p = resolver.path.replaceAll('\\', '/');
    final isTarget = p.contains('/lib/domain/entities/') ||
        p.contains('/lib/domain/value_objects/') ||
        p.endsWith('_state.dart') ||
        p.endsWith('_event.dart');
    if (!isTarget) return;

    context.registry.addFieldDeclaration((node) {
      if (node.isStatic || node.fields.isFinal || node.fields.isConst) return;
      reporter.atNode(node, code);
    });
  }
}

/// AST-backed STY-06: Blocks switch default: and wildcard `_ =>` catch-all branches in domain & features.
class AegisExhaustiveSwitchAstRule extends DartLintRule {
  const AegisExhaustiveSwitchAstRule()
      : super(
          code: const LintCode(
            name: 'aegis_exhaustive_switch',
            problemMessage: 'Catch-all default:/_ => branch forbidden. Enumerate all sealed/enum cases explicitly.',
          ),
        );

  @override
  void run(CustomLintResolver resolver, ErrorReporter reporter, CustomLintContext context) {
    final p = resolver.path.replaceAll('\\', '/');
    if (!p.contains('/lib/domain/') && !p.contains('/lib/features/')) return;
    context.registry.addSwitchDefault((node) => reporter.atNode(node, code));
    context.registry.addWildcardPattern((node) {
      if (node.parent is SwitchExpressionCase) {
        reporter.atNode(node, code);
      }
    });
  }
}
