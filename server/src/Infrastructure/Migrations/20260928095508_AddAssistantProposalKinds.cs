using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddAssistantProposalKinds : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<Guid>(
                name: "ChangedEventId",
                table: "AssistantProposals",
                type: "uuid",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Kind",
                table: "AssistantProposals",
                type: "character varying(16)",
                maxLength: 16,
                nullable: false,
                defaultValue: "create");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "ChangedEventId",
                table: "AssistantProposals");

            migrationBuilder.DropColumn(
                name: "Kind",
                table: "AssistantProposals");
        }
    }
}
