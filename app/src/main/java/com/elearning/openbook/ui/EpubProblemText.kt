package com.elearning.openbook.ui

import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import com.elearning.openbook.R
import com.elearning.openbook.model.EpubProblem

/** One localized line per problem, so four different faults never share one vague message. */
@Composable
fun epubProblemText(problem: EpubProblem): String = stringResource(
    when (problem) {
        EpubProblem.NOT_ZIP -> R.string.epub_error_not_zip
        EpubProblem.NO_CONTAINER -> R.string.epub_error_no_container
        EpubProblem.NO_OPF -> R.string.epub_error_no_opf
        EpubProblem.EMPTY_SPINE -> R.string.epub_error_empty_spine
        EpubProblem.DRM -> R.string.epub_error_drm
        EpubProblem.TOO_LARGE -> R.string.epub_error_too_large
        EpubProblem.GENERIC -> R.string.epub_error_generic
    },
)

@Composable
fun bookProblemText(failure: Throwable): String {
    if (failure is com.elearning.openbook.model.EpubException) return epubProblemText(failure.problem)
    val reason = (failure as? com.elearning.openbook.formats.BookImportException)?.reason
    return stringResource(when (reason) {
        com.elearning.openbook.formats.BookImportError.UNSUPPORTED -> R.string.book_error_unsupported
        com.elearning.openbook.formats.BookImportError.PROTECTED -> R.string.book_error_protected
        com.elearning.openbook.formats.BookImportError.TOO_LARGE -> R.string.book_error_too_large
        com.elearning.openbook.formats.BookImportError.UNSUPPORTED_LAYOUT -> R.string.book_error_layout
        com.elearning.openbook.formats.BookImportError.UNSUPPORTED_CODEC -> R.string.book_error_codec
        else -> R.string.book_error_corrupt
    })
}
