## Set repository topics

You can now replace the topics on a repository. Call `SetRepositoryTopics(owner, repo_name, names, creds)` or `repository.set_topics(names)`. Pass every topic you want to keep. An empty array clears all topics.

GitHub saves the names in lowercase. On success, the promise gives you the names GitHub returned. Check the topics before you retry a failed request. GitHub can accept the change even if the client cannot read the response.
