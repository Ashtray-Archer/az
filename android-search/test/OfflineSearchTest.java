package org.isomorphisms.az.search;

import static org.junit.Assert.*;
import android.content.Intent;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.TextView;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.Shadows;
import org.robolectric.annotation.Config;
import org.robolectric.shadows.ShadowApplication;
import org.robolectric.util.ReflectionHelpers;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = {29, 34}, manifest = Config.NONE)
public final class OfflineSearchTest {
    @Test @Config(qualifiers = "notnight")
    public void lightSystem() { exercise(); }
    @Test @Config(qualifiers = "night")
    public void darkSystem() { exercise(); }

    private static Intent response(int exit) {
        Bundle values = new Bundle();
        values.putInt("exitCode", exit);
        values.putString("stderr", "fixture failure");
        values.putString("stdout", SearchResults.HEADER +
            "\nB012345678\t23.45\tUSD\thttps://example.test/book\tTest Book\n");
        return new Intent("org.isomorphisms.az.TERMUX_SEARCH_RESULT")
            .putExtra(SearchActivity.EXTRA_QUERY, "Test Book").putExtra("result", values);
    }

    private static void oneRequest(ShadowApplication app) {
        Intent command = app.getNextStartedService();
        assertNotNull(command);
        assertEquals("com.termux.RUN_COMMAND", command.getAction());
        assertArrayEquals(new String[] {"search", "Test Book"},
            command.getStringArrayExtra("com.termux.RUN_COMMAND_ARGUMENTS"));
        assertNull(app.getNextStartedService());
    }

    private static void exercise() {
        ShadowApplication app = Shadows.shadowOf(RuntimeEnvironment.getApplication());
        app.grantPermissions("com.termux.permission.RUN_COMMAND");
        SearchActivity screen = Robolectric.buildActivity(SearchActivity.class).setup().get();
        Button submit = ReflectionHelpers.getField(screen, "searchButton");
        EditText query = ReflectionHelpers.getField(screen, "search");
        TextView status = ReflectionHelpers.getField(screen, "status");
        ViewGroup rows = ReflectionHelpers.getField(screen, "results");
        ViewGroup content = screen.findViewById(android.R.id.content);
        assertEquals(0xff212121, ((ColorDrawable) content.getChildAt(0).getBackground()).getColor());
        assertEquals("Ready to search", status.getText().toString());
        assertTrue(submit.isEnabled());
        assertEquals(0xfff4f4f4, submit.getCurrentTextColor());
        assertEquals(0xff383838, ((GradientDrawable) submit.getBackground()).getColor().getDefaultColor());
        submit.performClick();
        assertNull(app.getNextStartedService());
        assertEquals("Enter something to search for", status.getText().toString());
        query.setText("Test Book");
        submit.performClick();
        oneRequest(app);
        assertFalse(submit.isEnabled());
        assertEquals(0xff858585, submit.getCurrentTextColor());
        assertEquals("—", status.getText().toString());
        screen.onNewIntent(response(1));
        assertTrue(submit.isEnabled());
        assertEquals("Test Book", query.getText().toString());
        assertEquals("AZ search failed · fixture failure", status.getText().toString());
        submit.performClick();
        oneRequest(app);
        assertFalse(submit.isEnabled());
        screen.onNewIntent(response(0));
        assertTrue(submit.isEnabled());
        assertEquals(0xfff4f4f4, submit.getCurrentTextColor());
        assertEquals("1 loaded result", status.getText().toString());
        assertEquals(1, rows.getChildCount());
        ViewGroup card = (ViewGroup) rows.getChildAt(0);
        assertEquals(0xff2f2f2f, ((GradientDrawable) card.getBackground()).getColor().getDefaultColor());
        assertEquals("Test Book", ((TextView) card.getChildAt(0)).getText().toString());
        assertEquals(0xfff4f4f4, ((TextView) card.getChildAt(0)).getCurrentTextColor());
        assertEquals(0xffb4b4b4, ((TextView) card.getChildAt(1)).getCurrentTextColor());
        assertNull(app.getNextStartedService());
    }
}
