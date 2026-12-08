// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'token_status_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TokenStatusModel _$TokenStatusModelFromJson(Map<String, dynamic> json) =>
    TokenStatusModel(
      exceeded: json['exceeded'] as bool,
      creditsUsed: (json['credits_used'] as num).toDouble(),
      maxCredits: (json['max_credits'] as num).toDouble(),
      creditsAvailable: (json['credits_available'] as num).toDouble(),
      percentage: (json['percentage'] as num).toDouble(),
    );

Map<String, dynamic> _$TokenStatusModelToJson(TokenStatusModel instance) =>
    <String, dynamic>{
      'exceeded': instance.exceeded,
      'credits_used': instance.creditsUsed,
      'max_credits': instance.maxCredits,
      'credits_available': instance.creditsAvailable,
      'percentage': instance.percentage,
    };
