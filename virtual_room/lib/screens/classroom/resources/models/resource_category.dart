enum ResourceCategory {
  lecture('Lecture'),
  reference('Reference'),
  video('Video'),
  website('Website');

  const ResourceCategory(this.label);
  final String label;
}
