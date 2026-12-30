import 'angle_translation.dart';
import 'length_translation.dart';

/// Why a step holds, in words (intent 014, requirement 16): the rule
/// that derived it, as a reader would say it.
///
/// Every rule of `ddCoreRules` and the two arithmetic rules has an
/// entry, and `rule_reasons_test.dart` walks them and fails on one that
/// is missing, and on an entry no rule answers to. That test is what
/// lets this table exist. A rule name is an open string, and until
/// intent 014 the panel refused a table over them because a table can
/// fall behind the rule set and then describe a rule that did not run;
/// a table that cannot fall behind without a red test does not have
/// that fault. The rule's own name stays on screen, as the tooltip.
///
/// The words say why, not what: the step's own sentence says what. They
/// are a clause that follows "because", lower case, with no full stop.
const Map<String, String> ruleReasons = {
  'coll_transitive': 'two lines through the same two points are one line',
  'perp_coll': 'perpendicular to a line, so to every pair of points on it',
  'orthocentre': 'the three altitudes of a triangle meet in a point',
  'perp_perp_para': 'both perpendicular to the same line',
  'para_perp_perp': 'perpendicular to one of two parallel lines',
  'cong_transitive': 'both equal to the same length',
  'eqratio_transitive': 'both equal to the same ratio',
  'cyclic_fifth_point':
      'two circles through the same three points are one circle',
  'equidistant_cyclic': 'all the same distance from one point',
  'inscribed_angle': 'angles on the same chord of a circle',
  'inscribed_converse':
      'equal angles on the same segment put its ends and theirs on a circle',
  'midp_coll': 'a midpoint is on its segment',
  'midp_cong': 'a midpoint halves its segment',
  'coll_cong_midp': 'on the segment and equally far from its ends',
  'midline_para': 'the line through two midpoints of a triangle',
  'perp_bisector': 'both points are equally far from the two ends',
  'isosceles_base': 'base angles of an isosceles triangle',
  'isosceles_converse': 'a triangle with equal base angles is isosceles',
  'intercept_eqratio': 'parallel lines cut proportional segments',
  'sas_simtri': 'two sides in proportion and the angle between them',
  'aa_simtri': 'two equal angles',
  'sss_simtri': 'three sides in proportion',
  'simtri_eqratio': 'matching sides of similar triangles',
  'contri_cong': 'matching sides of congruent triangles',
  'simtri_cong_contri': 'similar, with one pair of matching sides equal',
  'tangent_lengths': 'the two tangents from a point to a circle',
  'tangent_chord': 'the angle between a tangent and a chord',
  'perp_from_inclination': 'the same angle as between two perpendicular lines',
  angleArithmeticRule: 'adding up angles',
  lengthArithmeticRule: 'multiplying lengths',
};

/// The words for [rule], or its own name with spaces where the table
/// has none.
///
/// The fallback is for a rule table this file has not seen (a caller
/// may hand the engine its own), and is the mechanical reading the
/// panel used for every rule before: it cannot say something false
/// about a rule, only something terse.
String ruleReason(String rule) =>
    ruleReasons[rule] ?? rule.replaceAll('_', ' ');
