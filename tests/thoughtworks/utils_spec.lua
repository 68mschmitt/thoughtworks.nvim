describe("thoughtworks.utils", function()
  local utils = require("thoughtworks.utils")

  describe("generate_uuid()", function()
    it("generates valid UUID format", function()
      local uuid = utils.generate_uuid()
      assert.is_not_nil(uuid)
      assert.equals(36, #uuid)
      assert.matches("%x%x%x%x%x%x%x%x%-%x%x%x%x%-4%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x", uuid)
    end)

    it("generates unique UUIDs", function()
      local uuid1 = utils.generate_uuid()
      local uuid2 = utils.generate_uuid()
      assert.is_not.equals(uuid1, uuid2)
    end)
  end)

  describe("slugify()", function()
    it("converts spaces to hyphens", function()
      assert.equals("hello-world", utils.slugify("hello world"))
    end)

    it("converts to lowercase", function()
      assert.equals("hello-world", utils.slugify("Hello World"))
    end)

    it("removes special characters", function()
      assert.equals("hello-world", utils.slugify("hello!@#$%world"))
    end)

    it("collapses multiple hyphens", function()
      assert.equals("hello-world", utils.slugify("hello---world"))
    end)

    it("handles empty string", function()
      assert.equals("", utils.slugify(""))
      assert.equals("", utils.slugify(nil))
    end)
  end)

  describe("is_empty()", function()
    it("returns true for nil", function()
      assert.is_true(utils.is_empty(nil))
    end)

    it("returns true for empty string", function()
      assert.is_true(utils.is_empty(""))
    end)

    it("returns true for whitespace-only string", function()
      assert.is_true(utils.is_empty("   "))
    end)

    it("returns false for non-empty string", function()
      assert.is_false(utils.is_empty("hello"))
    end)
  end)
end)
