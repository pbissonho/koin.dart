## Unreleased

- BREAKING: requires Dart 3.7 or newer.
- Supports bloc 8.1 and 9.
- `pedantic` and `test_coverage` are no longer dependencies; lints come from
  `package:lints`.

## 0.2.0-nullsafety.1

- BREAKING: Migrate to bloc 7.0.0.
- BREAKING: Rename 'cubit' to 'bloc'
- BREAKING: Rename 'scopeOneCubit' to 'scopeOneBloc'
- BREAKING: Rename 'scopedCubit' to 'scopedBloc'


- Define a bloc or cubit in the same way:


   Define the Cubit or Bloc:
   ```
    final myModule = Module()..bloc((s) => MyBloc());
  
   // or
 
    final myModule = Module()..bloc((s) => MyCubit());
  
   ```



## 0.2.0-nullsafety.0 

- BREAKING: Migrate to null-safety

## 0.1.2

- Update to koin v0.14.0

## 0.1.2

- Update to koin v0.14.0

## 0.1.1

- Update to koin v0.13.0

## 0.1.0

- Initial version
