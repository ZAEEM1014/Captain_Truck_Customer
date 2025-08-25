import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../constants/app_colors.dart';

class AddressAutocompleteField extends StatefulWidget {
  final String hint;
  final TextEditingController controller;
  final IconData? prefixIcon;
  final Function(String)? onAddressSelected;

  const AddressAutocompleteField({
    super.key,
    required this.hint,
    required this.controller,
    this.prefixIcon,
    this.onAddressSelected,
  });

  @override
  State<AddressAutocompleteField> createState() =>
      _AddressAutocompleteFieldState();
}

class _AddressAutocompleteFieldState extends State<AddressAutocompleteField> {
  List<AddressSuggestion> suggestions = [];
  bool isLoading = false;
  OverlayEntry? overlayEntry;
  final LayerLink layerLink = LayerLink();
  final FocusNode focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    focusNode.addListener(() {
      if (!focusNode.hasFocus) {
        // Hide suggestions when focus is lost
        _clearSuggestions();
      }
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    focusNode.dispose();
    _hideSuggestions();
    super.dispose();
  }

  void _onTextChanged() {
    final query = widget.controller.text.trim();
    if (query.length >= 3) {
      _searchAddresses(query);
    } else {
      setState(() {
        suggestions = [];
      });
      _hideSuggestions();
    }
  }

  void _clearSuggestions() {
    setState(() {
      suggestions = [];
    });
    _hideSuggestions();
  }

  Future<void> _searchAddresses(String query) async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final encodedQuery = Uri.encodeComponent(query);
      // Improve search by adding Pakistan context and better parameters
      final url =
          'https://nominatim.openstreetmap.org/search?format=json&addressdetails=1&limit=5&countrycodes=pk&q=$encodedQuery Pakistan';

      final response = await http
          .get(
            Uri.parse(url),
            headers: {
              'User-Agent': 'CustomerApp/1.0.0',
              'Accept-Language': 'en',
            },
          )
          .timeout(Duration(seconds: 8));

      if (response.statusCode == 200 && mounted) {
        final List<dynamic> data = json.decode(response.body);
        final newSuggestions = data
            .map((item) => AddressSuggestion.fromJson(item))
            .where((suggestion) => suggestion.displayName.isNotEmpty)
            .toList();

        setState(() {
          suggestions = newSuggestions;
          isLoading = false;
        });

        if (suggestions.isNotEmpty) {
          _showSuggestions();
        } else {
          _hideSuggestions();
        }
      }
    } catch (e) {
      print('Address search error: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
          suggestions = [];
        });
        _hideSuggestions();
      }
    }
  }

  void _showSuggestions() {
    _hideSuggestions();

    overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: MediaQuery.of(context).size.width - 64, // Account for padding
        child: CompositedTransformFollower(
          link: layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 60),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 200),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: suggestions.length,
                itemBuilder: (context, index) {
                  final suggestion = suggestions[index];
                  return ListTile(
                    dense: true,
                    leading: Icon(
                      FontAwesomeIcons.locationDot,
                      color: AppColors.primary,
                      size: 16,
                    ),
                    title: Text(
                      suggestion.displayName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontFamily: 'Poppins',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      // Set the selected address
                      widget.controller.text = suggestion.displayName;

                      // Clear suggestions immediately
                      _clearSuggestions();

                      // Call the callback
                      widget.onAddressSelected?.call(suggestion.displayName);

                      // Remove focus to hide keyboard
                      focusNode.unfocus();
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(overlayEntry!);
  }

  void _hideSuggestions() {
    overlayEntry?.remove();
    overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Focus the text field when tapped
        if (!focusNode.hasFocus) {
          focusNode.requestFocus();
        }
      },
      child: CompositedTransformTarget(
        link: layerLink,
        child: TextField(
          controller: widget.controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: widget.prefixIcon != null
                ? Icon(widget.prefixIcon, color: AppColors.primary, size: 18)
                : null,
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoading)
                  Container(
                    width: 20,
                    height: 20,
                    padding: const EdgeInsets.all(12),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                if (widget.controller.text.isNotEmpty && !isLoading)
                  IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    onPressed: () {
                      widget.controller.clear();
                      _clearSuggestions();
                      focusNode.unfocus();
                    },
                  ),
              ],
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            filled: true,
            fillColor: AppColors.fieldBackground,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
          style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
          onSubmitted: (value) {
            // Clear suggestions when user submits
            _clearSuggestions();
          },
        ),
      ),
    );
  }
}

class AddressSuggestion {
  final String displayName;
  final double latitude;
  final double longitude;

  AddressSuggestion({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  factory AddressSuggestion.fromJson(Map<String, dynamic> json) {
    return AddressSuggestion(
      displayName: json['display_name'] ?? '',
      latitude: double.tryParse(json['lat'] ?? '0') ?? 0.0,
      longitude: double.tryParse(json['lon'] ?? '0') ?? 0.0,
    );
  }
}
