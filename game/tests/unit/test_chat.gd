extends GutTest
## Chat lines: what may be said, and the plaza side (docs/09 §11).


func test_clean_line() -> void:
	assert_eq(ChatText.clean("  Salut\n\ttoi\u200b !  "), "Salut toi !")
	assert_eq(ChatText.clean("\u0007 \n"), "")
	assert_eq(ChatText.clean("x".repeat(200)).length(), ChatText.MAX)
	assert_eq(ChatText.clean("Ça va ? 👋"), "Ça va ? 👋")


func test_markup_is_shown_as_typed() -> void:
	var box: ChatBox = ChatBox.new()
	add_child_autofree(box)
	box.add_line("[color=red]Eve", "[url=x]clic[/url]")
	var line: RichTextLabel = box._history.get_child(0)
	assert_string_contains(line.get_parsed_text(), "[color=red]Eve")
	assert_string_contains(line.get_parsed_text(), "[url=x]clic[/url]")
	for i: int in 10:
		box.add_line("Bob", str(i))
	assert_eq(box._history.get_child_count(), ChatBox.LINES)


func test_send_cleans_and_closes() -> void:
	var box: ChatBox = ChatBox.new()
	add_child_autofree(box)
	watch_signals(box)
	box.open()
	box._submit("   ")
	assert_signal_not_emitted(box, "sent")
	box._submit(" yo\n")
	assert_signal_emitted_with_parameters(box, "sent", ["yo"])
	assert_false(box.is_writing())
