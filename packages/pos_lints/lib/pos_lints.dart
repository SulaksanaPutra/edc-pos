import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/error/listener.dart';
import 'package:custom_lint_builder/custom_lint_builder.dart';

PluginBase createPlugin() => _PosLintsPlugin();

class _PosLintsPlugin extends PluginBase {
  @override
  List<LintRule> getLintRules(CustomLintConfigs configs) => const [
    ZeroDoubleDomainRule(),
    NoTextStyleFontSizeRule(),
    StrictImmutabilityAstRule(),
    ExhaustiveSwitchAstRule(),
  ];
}

class ZeroDoubleDomainRule extends DartLintRule {
  const ZeroDoubleDomainRule()
    : super(
        code: const LintCode(
          name: 'zero_double_domain',
          problemMessage:
              'Floating-point type (double/num) is strictly forbidden in lib/domain/. Use int minor units or bps.',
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

class NoTextStyleFontSizeRule extends DartLintRule {
  const NoTextStyleFontSizeRule()
    : super(
        code: const LintCode(
          name: 'no_raw_textstyle_fontsize',
          problemMessage:
              'Raw TextStyle(fontSize: ...) is forbidden in lib/features/. Use PosTypography.* or textTheme.',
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

class StrictImmutabilityAstRule extends DartLintRule {
  const StrictImmutabilityAstRule()
    : super(
        code: const LintCode(
          name: 'strict_immutability',
          problemMessage:
              'Mutable non-final fields are forbidden in domain entities, value objects, and BLoC states/events.',
        ),
      );

  @override
  void run(CustomLintResolver resolver, ErrorReporter reporter, CustomLintContext context) {
    final p = resolver.path.replaceAll('\\', '/');
    final isTarget =
        p.contains('/lib/domain/entities/') ||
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

class ExhaustiveSwitchAstRule extends DartLintRule {
  const ExhaustiveSwitchAstRule()
    : super(
        code: const LintCode(
          name: 'exhaustive_switch',
          problemMessage:
              'Catch-all default:/_ => branch forbidden. Enumerate all sealed/enum cases explicitly.',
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
