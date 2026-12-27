## Read repository files, directories and READMEs

Use `GetRepositoryContent` or `Repository.get_content` to read a path at a branch, tag or commit. Pass `""` for the root directory. Use `GetRepositoryReadme` or `Repository.get_readme` for the preferred README.

```pony
repo.get_content("examples/README.md", "main")
repo.get_readme()
```

GitHub can return a file, an array of directory entries, a symlink or a submodule. Check `RepositoryFile.encoding` before decoding `content`. For `GetRepositoryContent` and `Repository.get_content`, GitHub supports full file content up to 1 MB and lists up to 1,000 entries per directory.
