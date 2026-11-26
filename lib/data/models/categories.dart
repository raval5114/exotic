class Category {
  final String id;
  final String parentId;
  final String name;
  final String url;
  final String status;
  final String? photo;
  final String? catIds;
  final String returnable;
  final List<Category> children;

  Category({
    required this.id,
    required this.parentId,
    required this.name,
    required this.url,
    required this.status,
    this.photo,
    this.catIds,
    required this.returnable,
    this.children = const [],
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    String s(dynamic v, [String d = '']) => v == null ? d : v.toString();
    String? n(dynamic v) => (v == null || v.toString().isEmpty) ? null : v.toString();
    return Category(
      id: s(json['pc_id']),
      parentId: s(json['pc_p_id'], '0'),
      name: s(json['pc_name']),
      url: s(json['pc_url']),
      status: s(json['pc_status'], '0'),
      photo: n(json['pc_photo']),
      catIds: n(json['pc_cat_id']),
      returnable: s(json['pc_return'], '0'),
      children: (json['children'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((child) => Category.fromJson(Map<String, dynamic>.from(child)))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pc_id': id,
      'pc_p_id': parentId,
      'pc_name': name,
      'pc_url': url,
      'pc_status': status,
      'pc_photo': photo,
      'pc_cat_id': catIds,
      'pc_return': returnable,
      'children': children.map((c) => c.toJson()).toList(),
    };
  }

  bool get isTopLevel => parentId == "0" || parentId.isEmpty;

  /// Sample category (shown only while the live list is empty).
  bool get isSample => id.startsWith('mock_');
}
