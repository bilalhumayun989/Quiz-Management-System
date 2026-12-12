import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/quiz_api.dart';
import '../theme/app_theme.dart';
import 'ad_ids.dart';

class RewardedTokenCard extends StatefulWidget {
  const RewardedTokenCard({
    super.key,
    required this.userId,
    required this.tokenBalance,
    required this.onBalanceChanged,
    required this.onRefresh,
  });

  final String? userId;
  final int? tokenBalance;
  final ValueChanged<int> onBalanceChanged;
  final Future<void> Function() onRefresh;

  @override
  State<RewardedTokenCard> createState() => _RewardedTokenCardState();
}

class _RewardedTokenCardState extends State<RewardedTokenCard> {
  RewardedAd? _ad;
  bool _loading = false;
  bool _showing = false;
  String? _message;
  int? _balanceAtReward;
  int? _displayBalance;

  bool get _isWeb => kIsWeb;
  bool get _canLoad => AdIds.isNativePlatform && widget.userId != null;

  @override
  void initState() {
    super.initState();
    _displayBalance = widget.tokenBalance;
    if (_canLoad) _loadAd();
  }

  @override
  void didUpdateWidget(covariant RewardedTokenCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tokenBalance != oldWidget.tokenBalance) {
      _displayBalance = widget.tokenBalance;
    }
    if (widget.userId != oldWidget.userId && _canLoad && _ad == null) {
      _loadAd();
    }
  }

  void _loadAd() {
    if (!_canLoad || _loading || _ad != null || !mounted) return;
    setState(() {
      _loading = true;
      _message = null;
    });
    unawaited(_loadAdAfterInitialization());
  }

  Future<void> _loadAdAfterInitialization() async {
    try {
      await AdIds.initialize();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'Ads are temporarily unavailable. Please try again.';
      });
      debugPrint('Rewarded ad initialization failed: $error');
      return;
    }
    if (!mounted) return;
    RewardedAd.load(
      adUnitId: AdIds.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _ad = ad;
            _loading = false;
          });
          ad.setServerSideOptions(ServerSideVerificationOptions(
            userId: widget.userId,
          ));
        },
        onAdFailedToLoad: (error) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _message = 'Ad unavailable. Try again shortly.';
          });
          debugPrint('Rewarded ad failed to load: $error');
        },
      ),
    );
  }

  Future<void> _watchAd() async {
    final ad = _ad;
    if (ad == null || _showing) return;
    setState(() {
      _ad = null;
      _showing = true;
      _message = null;
    });

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (closedAd) {
        closedAd.dispose();
        if (mounted) {
          setState(() => _showing = false);
          _loadAd();
        }
      },
      onAdFailedToShowFullScreenContent: (failedAd, error) {
        failedAd.dispose();
        if (!mounted) return;
        setState(() {
          _showing = false;
          _message = 'Could not show the ad. Please try again.';
        });
        _loadAd();
      },
    );
    ad.show(onUserEarnedReward: (_, reward) async {
      if (!mounted) return;
      if (kDebugMode && AdIds.rewarded.endsWith('/5224354917')) {
        try {
          final result = await QuizApi.post('/api/ads/test-reward', {
            'transactionId': _testTransactionId(),
            'adUnitId': AdIds.rewarded,
          });
          final balance = int.tryParse(result['tokenBalance']?.toString() ?? '');
          if (balance != null) widget.onBalanceChanged(balance);
          if (mounted) {
            setState(() {
              _displayBalance = balance ?? _displayBalance;
              _message = '${AdIds.rewardTokens} tokens added.';
            });
          }
        } catch (error) {
          if (mounted) {
            setState(() => _message = QuizApi.userMessage(error));
          }
        }
      } else {
        // Live rewards are granted only by AdMob's signed server callback.
        _balanceAtReward = _displayBalance ?? widget.tokenBalance ?? 0;
        unawaited(_refreshAfterServerReward());
      }
    });
    if (!kDebugMode || !AdIds.rewarded.endsWith('/5224354917')) {
      _loadAd();
    }
  }

  Future<void> _refreshAfterServerReward() async {
    await Future<void>.delayed(const Duration(seconds: 2));
    for (var attempt = 0; attempt < 5 && mounted; attempt++) {
      try {
        await widget.onRefresh();
        final profile = Map<String, dynamic>.from(
          await QuizApi.get('/api/auth/profile') as Map,
        );
        final newBalance = int.tryParse(
          (profile['tokenBalance'] ?? profile['token_balance'])?.toString() ?? '',
        );
        final initialBalance = _balanceAtReward ?? 0;
        if (newBalance != null) {
          widget.onBalanceChanged(newBalance);
          if (newBalance >= initialBalance + AdIds.rewardTokens) {
            if (mounted) {
              setState(() {
                _displayBalance = newBalance;
                _message = '${AdIds.rewardTokens} tokens added.';
              });
            }
            return;
          }
        }
      } catch (error) {
        debugPrint('Reward balance refresh failed: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    if (mounted) setState(() => _message = 'Reward confirmation is taking longer.');
  }

  String _testTransactionId() =>
      'test-${DateTime.now().microsecondsSinceEpoch}-${DateTime.now().millisecondsSinceEpoch}';

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFD43B),
          border: Border.all(color: ink, width: 1.4),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(children: [
          Container(
            width: 39,
            height: 39,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: ink, width: 1.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.play_circle_outline_rounded, color: ink, size: 25),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Earn ${AdIds.rewardTokens} tokens', style: const TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w900)),
              if (_displayBalance != null)
                Text('Balance: $_displayBalance tokens', style: const TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.w800)),
              Text(
                _isWeb ? 'Available in the Android or iOS app' : 'Watch a short ad to get tokens',
                style: const TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.w600),
              ),
              if (_message != null) ...[
                const SizedBox(height: 3),
                Text(_message!, style: const TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.w700)),
              ],
            ]),
          ),
          const SizedBox(width: 7),
          SizedBox(
            height: 34,
            child: FilledButton(
              onPressed: _isWeb
                  ? null
                  : _showing
                      ? null
                      : _ad == null
                          ? _loadAd
                          : _watchAd,
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: Colors.white,
                disabledBackgroundColor: ink.withValues(alpha: .55),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                _isWeb ? 'Mobile only' : _showing ? 'Playing' : _loading ? 'Loading' : _ad == null ? 'Retry' : 'Watch ad',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ]),
      );
}
